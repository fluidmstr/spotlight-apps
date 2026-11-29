// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import crypto.sha256
import json
import os
import strconv

const plan_format = 'sppm-plan-v1'

const alignment_lbas = 2048

const mib_bytes = 1024 * 1024

const esp_type_guid = 'c12a7328-f81f-11d2-ba4b-00a0c93ec93b'

const system_type_guid = 'ebd0a0a2-b9e5-4433-87c0-68b6b72699c7'

const recovery_type_guid = 'de94bba4-06d1-4d40-a16a-bfd50179d6ac'

struct PlanPartition {
	index       int
	role        string
	type_guid   string
	unique_guid string
	start_lba   u64
	end_lba     u64
	name        string
	attributes  u64
}

struct PlanContent {
	format                 string
	app_version            string
	source_scheme          string
	source_metadata_sha256 string
	sector_size            int
	image_size             u64
	disk_guid              string
	first_usable           u64
	last_usable            u64
	entry_count            int
	entry_size             int
	partitions             []PlanPartition
}

struct Plan {
	PlanContent
mut:
	digest string
}

struct PlanRequest {
	esp_mib      int
	system_mib   int
	recovery_mib int
}

fn parse_mib(text string, label string) !int {
	if text.len == 0 {
		return error('${label} is empty')
	}
	for character in text {
		if character < `0` || character > `9` {
			return error('${label} must be a positive decimal MiB value')
		}
	}
	value := strconv.parse_uint(text, 10, 32)!
	if value == 0 || value > 1024 * 1024 {
		return error('${label} is outside the supported range')
	}
	return int(value)
}

fn validate_request_size(role string, size_mib int) ! {
	minimum := match role {
		'esp' { 64 }
		'system' { 256 }
		'recovery' { 128 }
		else { 1 }
	}

	if size_mib < minimum {
		return error('${role} requires at least ${minimum} MiB')
	}
}

fn plan_digest(content PlanContent) string {
	return sha256.hexhash(json.encode(content))
}

fn seal_plan(mut plan Plan) {
	plan.digest = plan_digest(plan.PlanContent)
}

fn plan_json(plan Plan) string {
	return json.encode(plan) + '\n'
}

fn read_plan(path string) !Plan {
	metadata := os.stat(path)!
	if metadata.get_filetype() != .regular || metadata.size > 1024 * 1024 {
		return error('plan must be a regular JSON file no larger than 1 MiB')
	}
	text := os.read_file(path)!.trim_space()
	plan := json.decode(Plan, text)!
	if json.encode(plan) != text {
		return error('plan JSON is not canonical; unknown, duplicate, or mistyped fields are rejected')
	}
	if !is_sha256_hex(plan.digest) {
		return error('plan digest must be 64 lowercase hexadecimal characters')
	}
	if plan.digest != plan_digest(plan.PlanContent) {
		return error('plan digest mismatch')
	}
	return plan
}

fn is_sha256_hex(text string) bool {
	if text.len != 64 {
		return false
	}
	for character in text {
		if !((character >= `0` && character <= `9`) || (character >= `a` && character <= `f`)) {
			return false
		}
	}
	return true
}

fn expected_disk_guid(layout DiskLayout) !string {
	if layout.scheme == 'gpt' {
		return layout.header.disk_guid
	}
	mut hash := sha256.sum('sppm-disk-guid-v1\0${layout.metadata_sha256}'.bytes())
	hash[6] = (hash[6] & 0x0f) | 0x40
	hash[8] = (hash[8] & 0x3f) | 0x80
	return format_guid(hash)
}

fn expected_geometry(layout DiskLayout) !(u64, u64, int, int) {
	if layout.scheme == 'gpt' {
		return layout.header.first_usable, layout.header.last_usable, layout.header.entry_count, layout.header.entry_size
	}
	array_sectors := u64(128 * 128) / sector_size
	return 2 + array_sectors, layout.total_lbas - 2 - array_sectors, 128, 128
}

fn deterministic_unique_guid(disk_guid string, role string, start_lba u64) !string {
	mut hash := sha256.sum('sppm-partition-guid-v1\0${disk_guid}\0${role}\0${start_lba}'.bytes())
	hash[6] = (hash[6] & 0x0f) | 0x40
	hash[8] = (hash[8] & 0x3f) | 0x80
	return format_guid(hash)
}

fn find_aligned_gap(first u64, last u64, existing []GptPartition, sectors u64) !u64 {
	mut cursor := first
	mut ordered := existing.clone()
	ordered.sort(a.start_lba < b.start_lba)
	for partition in ordered {
		candidate := align_up(cursor, alignment_lbas)!
		if candidate >= partition.start_lba {
			if partition.end_lba == ~u64(0) {
				return error('no aligned free range remains')
			}
			cursor = partition.end_lba + 1
			continue
		}
		if sectors - 1 <= partition.start_lba - candidate && candidate + sectors - 1 <= last {
			return candidate
		}
		if partition.end_lba == u64(-1) {
			return error('no aligned free range remains')
		}
		cursor = partition.end_lba + 1
	}
	candidate := align_up(cursor, alignment_lbas)!
	if candidate <= last && sectors - 1 <= last - candidate {
		return candidate
	}
	return error('insufficient contiguous aligned capacity')
}

fn create_plan(layout DiskLayout, request PlanRequest) !Plan {
	validate_request_size('esp', request.esp_mib)!
	validate_request_size('system', request.system_mib)!
	validate_request_size('recovery', request.recovery_mib)!
	if layout.scheme == 'mbr' {
		for partition in layout.mbr_partitions {
			if partition.type_code != 0xee {
				return error('populated MBR images cannot be converted without payload migration')
			}
		}
	}
	if layout.scheme !in ['empty', 'mbr', 'gpt'] {
		return error('unsupported source layout')
	}
	first, last, entry_count, entry_size := expected_geometry(layout)!
	if layout.partitions.len + 3 > entry_count {
		return error('GPT has no free entries for the three requested partitions')
	}
	disk_guid := expected_disk_guid(layout)!
	mut planned := []PlanPartition{}
	for partition in layout.partitions {
		planned << PlanPartition{
			index:       partition.index
			role:        'existing'
			type_guid:   partition.type_guid
			unique_guid: partition.unique_guid
			start_lba:   partition.start_lba
			end_lba:     partition.end_lba
			name:        partition.name
			attributes:  partition.attributes
		}
	}
	mut occupied := layout.partitions.clone()
	roles := ['esp', 'system', 'recovery']
	sizes := [request.esp_mib, request.system_mib, request.recovery_mib]
	type_guids := [esp_type_guid, system_type_guid, recovery_type_guid]
	names := ['Spotlight ESP', 'Spotlight System', 'Spotlight Recovery']
	for role_index in 0 .. roles.len {
		sectors := u64(sizes[role_index]) * mib_bytes / sector_size
		start := find_aligned_gap(first, last, occupied, sectors)!
		end := start + sectors - 1
		mut index := 0
		for index < entry_count && planned.any(it.index == index) {
			index++
		}
		if index >= entry_count {
			return error('GPT has no free partition index')
		}
		planned << PlanPartition{
			index:       index
			role:        roles[role_index]
			type_guid:   type_guids[role_index]
			unique_guid: deterministic_unique_guid(disk_guid, roles[role_index], start)!
			start_lba:   start
			end_lba:     end
			name:        names[role_index]
			attributes:  0
		}
		occupied << GptPartition{
			index:     index
			start_lba: start
			end_lba:   end
		}
	}
	planned.sort(a.index < b.index)
	mut plan := Plan{
		PlanContent: PlanContent{
			format:                 plan_format
			app_version:            app_version
			source_scheme:          layout.scheme
			source_metadata_sha256: layout.metadata_sha256
			sector_size:            sector_size
			image_size:             layout.image_size
			disk_guid:              disk_guid
			first_usable:           first
			last_usable:            last
			entry_count:            entry_count
			entry_size:             entry_size
			partitions:             planned
		}
	}
	seal_plan(mut plan)
	validate_plan(plan, layout)!
	return plan
}

fn validate_plan(plan Plan, layout DiskLayout) ! {
	if plan.format != plan_format || plan.app_version != app_version {
		return error('unsupported plan format or app version')
	}
	if plan.source_scheme != layout.scheme || plan.source_metadata_sha256 != layout.metadata_sha256 {
		return error('image partition metadata differs from the planned source')
	}
	if plan.sector_size != sector_size || plan.image_size != layout.image_size {
		return error('plan image size or sector size does not match')
	}
	first, last, entry_count, entry_size := expected_geometry(layout)!
	if plan.first_usable != first || plan.last_usable != last || plan.entry_count != entry_count
		|| plan.entry_size != entry_size {
		return error('plan GPT geometry does not match the image')
	}
	if plan.disk_guid != expected_disk_guid(layout)! {
		return error('plan disk GUID does not match the source')
	}
	if plan.partitions.len > entry_count {
		return error('plan has too many partition entries')
	}
	mut indices := map[int]bool{}
	mut unique_guids := map[string]bool{}
	mut roles := map[string]int{}
	for partition in plan.partitions {
		if partition.index < 0 || partition.index >= entry_count || indices[partition.index] {
			return error('plan has an invalid or duplicate partition index')
		}
		indices[partition.index] = true
		decode_guid(partition.type_guid)!
		decode_guid(partition.unique_guid)!
		if unique_guids[partition.unique_guid] {
			return error('plan has a duplicate partition unique GUID')
		}
		unique_guids[partition.unique_guid] = true
		if partition.start_lba < first || partition.end_lba > last
			|| partition.start_lba > partition.end_lba {
			return error('plan partition ${partition.index} is outside the usable range')
		}
		encode_partition_name(partition.name)!
		roles[partition.role]++
	}
	for role in ['existing', 'esp', 'system', 'recovery'] {
		expected := if role == 'existing' { layout.partitions.len } else { 1 }
		if roles[role] != expected {
			return error('plan must contain ${expected} ${role} partition entries')
		}
	}
	for source in layout.partitions {
		mut found := false
		for partition in plan.partitions {
			if partition.role == 'existing' && partition.index == source.index {
				if partition.type_guid != source.type_guid
					|| partition.unique_guid != source.unique_guid
					|| partition.start_lba != source.start_lba
					|| partition.end_lba != source.end_lba || partition.name != source.name
					|| partition.attributes != source.attributes {
					return error('plan attempts to alter existing GPT entry ${source.index}')
				}
				found = true
			}
		}
		if !found {
			return error('plan drops existing GPT entry ${source.index}')
		}
	}
	expected_types := {
		'esp':      esp_type_guid
		'system':   system_type_guid
		'recovery': recovery_type_guid
	}
	expected_names := {
		'esp':      'Spotlight ESP'
		'system':   'Spotlight System'
		'recovery': 'Spotlight Recovery'
	}
	for partition in plan.partitions {
		if partition.role == 'existing' {
			continue
		}
		partition_size_mib := int((partition.end_lba - partition.start_lba + 1) * sector_size / mib_bytes)
		validate_request_size(partition.role, partition_size_mib)!
		if partition.type_guid != expected_types[partition.role]
			|| partition.name != expected_names[partition.role] || partition.attributes != 0 {
			return error('plan ${partition.role} type, name, or attributes are invalid')
		}
		sectors := u64(partition_size_mib) * mib_bytes / sector_size
		if partition.end_lba - partition.start_lba + 1 != sectors
			|| partition.start_lba % alignment_lbas != 0 {
			return error('plan ${partition.role} size or 1 MiB alignment is invalid')
		}
	}
	mut ordered := plan.partitions.clone()
	ordered.sort(a.start_lba < b.start_lba)
	for index in 1 .. ordered.len {
		if ordered[index].start_lba <= ordered[index - 1].end_lba {
			return error('plan partitions overlap')
		}
	}
}
