// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import json
import os

const backup_magic = 'SPPMBK01'.bytes()

struct Journal {
mut:
	format                 string
	app_version            string
	state                  string
	image                  string
	image_size             u64
	plan_sha256            string
	source_metadata_sha256 string
	result_metadata_sha256 string
	backup                 string
	write_order            []string
	note                   string
}

struct ApplyResult {
	metadata_sha256 string
	journal_path    string
	backup_path     string
}

fn journal_path(image string) string {
	return image + '.sppm-journal'
}

fn backup_path(image string) string {
	return image + '.sppm-backup'
}

fn write_journal(mut handle FileHandle, journal Journal) ! {
	handle.truncate(0)!
	text := json.encode(journal) + '\n'
	written := handle.write_at(0, text.bytes())!
	if written != text.len {
		return error('short journal write')
	}
	handle.sync()!
}

fn record_failure(mut handle FileHandle, mut journal Journal, stage string, detail string) {
	journal.state = 'failed'
	journal.note = '${stage}: ${detail}'
	write_journal(mut handle, journal) or {}
}

fn backup_offsets(layout DiskLayout) !(u64, u64, u64, u64, u64, u64) {
	mbr_offset := u64(sector_size)
	if layout.scheme != 'gpt' {
		return mbr_offset, 0, 0, 0, 0, 0
	}
	primary_header_offset := u64(2 * sector_size)
	primary_array_offset := u64(3 * sector_size)
	backup_array_offset := primary_array_offset + u64(layout.primary_array.len)
	backup_header_offset := backup_array_offset + u64(layout.backup_array.len)
	return mbr_offset, primary_header_offset, primary_array_offset, backup_array_offset, backup_header_offset, u64(sector_size)
}

fn build_backup(layout DiskLayout) ![]u8 {
	mbr_offset, primary_header_offset, primary_array_offset, backup_array_offset, backup_header_offset, backup_header_size :=
		backup_offsets(layout)!
	mut payload_size := u64(layout.mbr.len)
	if layout.scheme == 'gpt' {
		payload_size = backup_header_offset + backup_header_size - mbr_offset
	}
	if payload_size > 16 * 1024 * 1024 {
		return error('GPT backup exceeds the 16 MiB safety limit')
	}
	mut result := []u8{len: int(u64(sector_size) + payload_size)}
	copy(mut result[..8], backup_magic)
	put_u32_le(mut result, 8, 1)
	put_u32_le(mut result, 12, sector_size)
	put_u64_le(mut result, 16, layout.image_size)
	put_u32_le(mut result, 24, u32(sector_size))
	scheme_id := match layout.scheme {
		'empty' { u32(0) }
		'mbr' { u32(1) }
		else { u32(2) }
	}

	put_u32_le(mut result, 28, scheme_id)
	put_u64_le(mut result, 32, mbr_offset)
	put_u64_le(mut result, 40, primary_header_offset)
	put_u64_le(mut result, 48, primary_array_offset)
	put_u64_le(mut result, 56, u64(layout.primary_array.len))
	put_u64_le(mut result, 64, backup_array_offset)
	put_u64_le(mut result, 72, u64(layout.backup_array.len))
	put_u64_le(mut result, 80, backup_header_offset)
	put_u64_le(mut result, 88, backup_header_size)
	copy(mut result[96..160], layout.metadata_sha256.bytes())
	put_u32_le(mut result, 160, crc32(result[..160]))
	copy(mut result[int(mbr_offset)..int(mbr_offset + u64(layout.mbr.len))], layout.mbr)
	if layout.scheme == 'gpt' {
		copy(mut result[int(primary_header_offset)..int(primary_header_offset +
			u64(layout.primary_header.len))], layout.primary_header)
		copy(mut result[int(primary_array_offset)..int(primary_array_offset +
			u64(layout.primary_array.len))], layout.primary_array)
		copy(mut result[int(backup_array_offset)..int(backup_array_offset +
			u64(layout.backup_array.len))], layout.backup_array)
		copy(mut result[int(backup_header_offset)..int(backup_header_offset +
			u64(layout.backup_header.len))], layout.backup_header)
	}
	return result
}

fn prepare_backup(path string, layout DiskLayout) ! {
	backup := build_backup(layout)!
	mut handle := create_new_file(path)!
	defer {
		handle.close()
	}
	written := handle.write_at(0, backup)!
	if written != backup.len {
		return error('short backup write')
	}
	handle.sync()!
	stored := read_exact(mut handle, 0, backup.len)!
	if stored != backup {
		return error('backup readback mismatch')
	}
}

fn write_image_metadata(mut handle FileHandle, metadata BuiltMetadata) ! {
	handle.write_at(metadata.primary_array_lba * sector_size, metadata.primary_array)!
	handle.write_at(sector_size, metadata.primary_header)!
	handle.write_at(metadata.backup_header_lba * sector_size, metadata.backup_header)!
	handle.write_at(metadata.backup_array_lba * sector_size, metadata.backup_array)!
	handle.write_at(0, metadata.mbr)!
}

fn apply_plan(image string, plan_path string, confirmation string) !ApplyResult {
	plan := read_plan(plan_path)!
	if confirmation.len == 0 {
		return error('cancelled: destructive apply requires the exact plan digest')
	}
	if confirmation != plan.digest {
		return error('cancelled: confirmation digest does not match the plan')
	}
	mut handle := open_existing_file(image, true)!
	defer {
		handle.close()
	}
	handle.lock()!
	layout := parse_disk(mut handle)!
	validate_plan(plan, layout)!
	metadata := build_metadata(plan)!
	journal_file := journal_path(image)
	backup_file := backup_path(image)
	if os.exists(journal_file) || os.exists(backup_file) {
		return error('journal or backup already exists; refusing to overwrite recovery evidence')
	}
	mut journal_handle := create_new_file(journal_file)!
	defer {
		journal_handle.close()
	}
	mut journal := Journal{
		format:                 'sppm-journal-v1'
		app_version:            app_version
		state:                  'prepared'
		image:                  image
		image_size:             layout.image_size
		plan_sha256:            plan.digest
		source_metadata_sha256: layout.metadata_sha256
		backup:                 backup_file
		write_order:            ['primary_array', 'primary_header', 'backup_header', 'backup_array',
			'protective_mbr']
		note:                   'no image bytes have been written'
	}
	write_journal(mut journal_handle, journal)!
	prepare_backup(backup_file, layout) or {
		record_failure(mut journal_handle, mut journal, 'backup', err.msg())
		return error('${err.msg()}; image bytes are unchanged')
	}
	journal.state = 'backup_complete'
	journal.note = 'backup verified; image writes have not started'
	write_journal(mut journal_handle, journal) or {
		record_failure(mut journal_handle, mut journal, 'journal', err.msg())
		return error('${err.msg()}; image bytes are unchanged')
	}
	journal.note = 'partition metadata write started'
	write_image_metadata(mut handle, metadata) or {
		record_failure(mut journal_handle, mut journal, 'image_write', err.msg())
		return error('${err.msg()}; image may be partially modified; recover metadata from ${backup_file}')
	}
	handle.sync() or {
		record_failure(mut journal_handle, mut journal, 'image_sync', err.msg())
		return error('${err.msg()}; image may be partially modified; recover metadata from ${backup_file}')
	}
	verify_metadata(mut handle, metadata) or {
		record_failure(mut journal_handle, mut journal, 'readback', err.msg())
		return error('${err.msg()}; image may be partially modified; recover metadata from ${backup_file}')
	}
	journal.state = 'committed'
	journal.result_metadata_sha256 = metadata.sha256
	journal.note = 'metadata synced and verified by readback'
	write_journal(mut journal_handle, journal) or {
		return error('${err.msg()}; image metadata is verified but the journal is not marked committed')
	}
	return ApplyResult{
		metadata_sha256: metadata.sha256
		journal_path:    journal_file
		backup_path:     backup_file
	}
}
