// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import crypto.sha256

const sector_size = 512

const gpt_signature = 'EFI PART'.bytes()

const max_entry_count = 32768

const max_entry_size = 4096

const max_array_bytes = 4 * 1024 * 1024

struct MbrPartition {
	index     int
	type_code u8
	boot      bool
	start_lba u64
	sectors   u64
}

struct GptHeader {
	revision     u32
	header_size  u32
	current_lba  u64
	backup_lba   u64
	first_usable u64
	last_usable  u64
	disk_guid    string
	entry_lba    u64
	entry_count  int
	entry_size   int
	header_crc   u32
	array_crc    u32
}

struct GptPartition {
	index       int
	type_guid   string
	unique_guid string
	start_lba   u64
	end_lba     u64
	name        string
	attributes  u64
}

struct DiskLayout {
	scheme          string
	image_size      u64
	total_lbas      u64
	mbr             []u8
	mbr_partitions  []MbrPartition
	primary_header  []u8
	primary_array   []u8
	backup_array    []u8
	backup_header   []u8
	header          GptHeader
	partitions      []GptPartition
	metadata_sha256 string
}

fn read_exact(mut handle FileHandle, offset u64, length int) ![]u8 {
	mut result := []u8{len: length}
	handle.read_at(offset, mut result)!
	return result
}

fn parse_disk(mut handle FileHandle) !DiskLayout {
	size := handle.size
	if size < 2 * sector_size || size % sector_size != 0 {
		return error('image must be sector aligned and contain at least two complete sectors')
	}
	total_lbas := size / sector_size
	mbr := read_exact(mut handle, 0, sector_size)!
	if all_zero(mbr) {
		return DiskLayout{
			scheme:          'empty'
			image_size:      size
			total_lbas:      total_lbas
			mbr:             mbr
			metadata_sha256: metadata_digest(mbr, [], [], [], [])!
		}
	}
	if u16_le(mbr, 510) != 0xaa55 {
		return error('invalid MBR signature')
	}
	mbr_partitions := parse_mbr(mbr, total_lbas)!
	second_signature := read_exact(mut handle, sector_size, 8)!
	has_gpt := second_signature == gpt_signature
	if !has_gpt {
		return DiskLayout{
			scheme:          'mbr'
			image_size:      size
			total_lbas:      total_lbas
			mbr:             mbr
			mbr_partitions:  mbr_partitions
			metadata_sha256: metadata_digest(mbr, [], [], [], [])!
		}
	}
	protective_sectors := if total_lbas - 1 > u64(0xffffffff) {
		u64(0xffffffff)
	} else {
		total_lbas - 1
	}
	protective_count := u32(protective_sectors)
	for partition in mbr_partitions {
		if partition.type_code != 0xee || partition.start_lba != 1
			|| partition.sectors != u64(protective_count) {
			return error('GPT requires one exact protective MBR entry and no hybrid entries')
		}
	}
	if mbr_partitions.len != 1 {
		return error('GPT protective MBR is missing its 0xEE entry')
	}
	primary_raw := read_exact(mut handle, sector_size, sector_size)!
	primary := parse_gpt_header(primary_raw, 1, total_lbas, true)!
	array_sectors := gpt_array_sectors(primary)!
	primary_array := read_exact(mut handle, primary.entry_lba * sector_size,
		primary.entry_count * primary.entry_size)!
	if crc32(primary_array) != primary.array_crc {
		return error('primary GPT partition-array CRC32 mismatch')
	}
	backup_raw := read_exact(mut handle, (total_lbas - 1) * sector_size, sector_size)!
	backup := parse_gpt_header(backup_raw, total_lbas - 1, total_lbas, true)!
	if backup.disk_guid != primary.disk_guid || backup.first_usable != primary.first_usable
		|| backup.last_usable != primary.last_usable || backup.entry_count != primary.entry_count
		|| backup.entry_size != primary.entry_size {
		return error('primary and backup GPT geometry differs')
	}
	backup_array_lba := total_lbas - 1 - array_sectors
	backup_array := read_exact(mut handle, backup_array_lba * sector_size,
		primary.entry_count * primary.entry_size)!
	if crc32(backup_array) != backup.array_crc {
		return error('backup GPT partition-array CRC32 mismatch')
	}
	if backup_array != primary_array {
		return error('primary and backup GPT partition arrays differ')
	}
	partitions := parse_gpt_partitions(primary_array, primary)!
	return DiskLayout{
		scheme:          'gpt'
		image_size:      size
		total_lbas:      total_lbas
		mbr:             mbr
		mbr_partitions:  mbr_partitions
		primary_header:  primary_raw
		primary_array:   primary_array
		backup_array:    backup_array
		backup_header:   backup_raw
		header:          primary
		partitions:      partitions
		metadata_sha256: metadata_digest(mbr, primary_raw, primary_array, backup_array, backup_raw)!
	}
}

fn parse_mbr(mbr []u8, total_lbas u64) ![]MbrPartition {
	mut partitions := []MbrPartition{}
	for index in 0 .. 4 {
		offset := 446 + index * 16
		entry := mbr[offset..offset + 16]
		if all_zero(entry) {
			continue
		}
		if entry[0] != 0 && entry[0] != 0x80 {
			return error('MBR entry ${index} has an invalid boot flag')
		}
		start := u32_le(entry, 8)
		sectors := u32_le(entry, 12)
		if start == 0 || sectors == 0 {
			return error('MBR entry ${index} has an empty or zero-based range')
		}
		if u64(start) + u64(sectors) > total_lbas {
			return error('MBR entry ${index} extends beyond the image')
		}
		partitions << MbrPartition{
			index:     index
			type_code: entry[4]
			boot:      entry[0] == 0x80
			start_lba: u64(start)
			sectors:   u64(sectors)
		}
	}
	mut ordered := partitions.clone()
	ordered.sort(a.start_lba < b.start_lba)
	for index in 1 .. ordered.len {
		previous := ordered[index - 1]
		current := ordered[index]
		if current.start_lba < previous.start_lba + previous.sectors {
			return error('MBR entries ${previous.index} and ${current.index} overlap')
		}
	}
	return partitions
}

fn parse_gpt_header(raw []u8, expected_current u64, total_lbas u64, validate_crc bool) !GptHeader {
	if raw.len != sector_size || raw[..8] != gpt_signature {
		return error('invalid GPT header signature at LBA ${expected_current}')
	}
	revision := u32_le(raw, 8)
	header_size := u32_le(raw, 12)
	stored_crc := u32_le(raw, 16)
	if revision != 0x00010000 {
		return error('unsupported GPT revision ${revision:08x}')
	}
	if header_size < 92 || header_size > sector_size {
		return error('invalid GPT header size ${header_size}')
	}
	mut crc_input := raw[..header_size].clone()
	put_u32_le(mut crc_input, 16, 0)
	if validate_crc && crc32(crc_input) != stored_crc {
		return error('GPT header CRC32 mismatch at LBA ${expected_current}')
	}
	if u32_le(raw, 20) != 0 {
		return error('GPT reserved header field is nonzero')
	}
	current := u64_le(raw, 24)
	backup := u64_le(raw, 32)
	first := u64_le(raw, 40)
	last := u64_le(raw, 48)
	disk_guid := format_guid(raw[56..72])
	entry_lba := u64_le(raw, 72)
	entry_count := u32_le(raw, 80)
	entry_size := u32_le(raw, 84)
	if current != expected_current {
		return error('GPT current LBA does not match its location')
	}
	if backup >= total_lbas {
		return error('GPT backup LBA is outside the image')
	}
	if all_zero(raw[56..72]) {
		return error('GPT disk GUID is zero')
	}
	if entry_count < 128 || entry_count > max_entry_count || entry_size < 128
		|| entry_size > max_entry_size || entry_size % 128 != 0 {
		return error('unsupported GPT partition-array geometry')
	}
	array_bytes := u64(entry_count) * u64(entry_size)
	if array_bytes > max_array_bytes {
		return error('GPT partition array exceeds the ${max_array_bytes}-byte safety limit')
	}
	array_sectors := gpt_array_sectors(GptHeader{
		entry_count: int(entry_count)
		entry_size:  int(entry_size)
	})!
	if expected_current == 1 {
		if backup != total_lbas - 1 || entry_lba != 2 {
			return error('primary GPT header has invalid backup or array LBAs')
		}
		if 2 + array_sectors > first || first > last || array_sectors >= total_lbas - 1
			|| last >= total_lbas - 1 - array_sectors {
			return error('primary GPT usable range overlaps its metadata')
		}
	} else {
		if backup != 1 || entry_lba != total_lbas - 1 - array_sectors {
			return error('backup GPT header has invalid primary or array LBAs')
		}
		if first != u64_le(raw, 40) || last != u64_le(raw, 48) || first > last || last >= entry_lba {
			return error('backup GPT usable range overlaps its metadata')
		}
	}
	return GptHeader{
		revision:     revision
		header_size:  header_size
		current_lba:  current
		backup_lba:   backup
		first_usable: first
		last_usable:  last
		disk_guid:    disk_guid
		entry_lba:    entry_lba
		entry_count:  int(entry_count)
		entry_size:   int(entry_size)
		header_crc:   stored_crc
		array_crc:    u32_le(raw, 88)
	}
}

fn gpt_array_sectors(header GptHeader) !u64 {
	bytes := u64(header.entry_count) * u64(header.entry_size)
	return (bytes + sector_size - 1) / sector_size
}

fn parse_gpt_partitions(array []u8, header GptHeader) ![]GptPartition {
	if array.len != header.entry_count * header.entry_size {
		return error('GPT partition-array length is inconsistent')
	}
	mut partitions := []GptPartition{}
	mut unique_guids := map[string]bool{}
	for index in 0 .. header.entry_count {
		offset := index * header.entry_size
		entry := array[offset..offset + header.entry_size]
		if all_zero(entry) {
			continue
		}
		if all_zero(entry[..16]) {
			return error('unused GPT entry ${index} contains nonzero data')
		}
		if all_zero(entry[16..32]) {
			return error('GPT entry ${index} has a zero unique GUID')
		}
		type_guid := format_guid(entry[..16])
		unique_guid := format_guid(entry[16..32])
		if unique_guids[unique_guid] {
			return error('duplicate GPT partition unique GUID at entry ${index}')
		}
		unique_guids[unique_guid] = true
		start := u64_le(entry, 32)
		end := u64_le(entry, 40)
		attributes := u64_le(entry, 48)
		if start < header.first_usable || end > header.last_usable || start > end {
			return error('GPT entry ${index} is outside the usable range or reversed')
		}
		if attributes >> 48 != 0 {
			return error('GPT entry ${index} uses reserved attribute bits')
		}
		if !all_zero(entry[128..]) {
			return error('GPT entry ${index} has nonzero reserved bytes')
		}
		partitions << GptPartition{
			index:       index
			type_guid:   type_guid
			unique_guid: unique_guid
			start_lba:   start
			end_lba:     end
			name:        decode_partition_name(entry[56..128])!
			attributes:  attributes
		}
	}
	mut ordered := partitions.clone()
	ordered.sort(a.start_lba < b.start_lba)
	for index in 1 .. ordered.len {
		previous := ordered[index - 1]
		current := ordered[index]
		if current.start_lba <= previous.end_lba {
			return error('GPT entries ${previous.index} and ${current.index} overlap')
		}
	}
	return partitions
}

fn metadata_digest(mbr []u8, primary_header []u8, primary_array []u8, backup_array []u8,
	backup_header []u8) !string {
	mut digest := sha256.new()
	for section in [mbr, primary_header, primary_array, backup_array, backup_header] {
		length := u64(section.len).str()
		digest.write('${length}:'.bytes())!
		digest.write(section)!
	}
	return digest.sum([]).hex()
}
