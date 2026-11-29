// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

struct BuiltMetadata {
	mbr               []u8
	primary_header    []u8
	primary_array     []u8
	backup_array      []u8
	backup_header     []u8
	primary_array_lba u64
	backup_array_lba  u64
	backup_header_lba u64
	sha256            string
}

fn build_metadata(plan Plan) !BuiltMetadata {
	if plan.entry_count < 128 || plan.entry_count > max_entry_count || plan.entry_size < 128
		|| plan.entry_size > max_entry_size || plan.entry_size % 128 != 0
		|| plan.image_size < 2 * sector_size || plan.image_size % sector_size != 0 {
		return error('invalid GPT build geometry')
	}
	total_lbas := plan.image_size / sector_size
	array_bytes := plan.entry_count * plan.entry_size
	if array_bytes > max_array_bytes {
		return error('GPT build array exceeds safety limit')
	}
	array_sectors := u64(array_bytes) / sector_size
	backup_header_lba := total_lbas - 1
	backup_array_lba := backup_header_lba - array_sectors
	if backup_array_lba <= plan.last_usable || plan.first_usable > plan.last_usable {
		return error('GPT metadata overlaps the usable range')
	}
	mut array := []u8{len: array_bytes}
	for partition in plan.partitions {
		offset := partition.index * plan.entry_size
		type_guid := decode_guid(partition.type_guid)!
		unique_guid := decode_guid(partition.unique_guid)!
		copy(mut array[offset..offset + 16], type_guid)
		copy(mut array[offset + 16..offset + 32], unique_guid)
		put_u64_le(mut array, offset + 32, partition.start_lba)
		put_u64_le(mut array, offset + 40, partition.end_lba)
		put_u64_le(mut array, offset + 48, partition.attributes)
		name := encode_partition_name(partition.name)!
		copy(mut array[offset + 56..offset + 128], name)
	}
	mut mbr := []u8{len: sector_size}
	protective_sectors := if total_lbas - 1 > u64(0xffffffff) {
		u64(0xffffffff)
	} else {
		total_lbas - 1
	}
	mbr[446] = 0
	mbr[447] = 0
	mbr[448] = 2
	mbr[449] = 0
	mbr[450] = 0xee
	mbr[451] = 0xfe
	mbr[452] = 0xff
	mbr[453] = 0xff
	put_u32_le(mut mbr, 454, 1)
	put_u32_le(mut mbr, 458, u32(protective_sectors))
	put_u16_le(mut mbr, 510, 0xaa55)
	primary_header := build_gpt_header(plan, 1, backup_header_lba, 2, array)!
	backup_header := build_gpt_header(plan, backup_header_lba, 1, backup_array_lba, array)!
	return BuiltMetadata{
		mbr:               mbr
		primary_header:    primary_header
		primary_array:     array
		backup_array:      array.clone()
		backup_header:     backup_header
		primary_array_lba: 2
		backup_array_lba:  backup_array_lba
		backup_header_lba: backup_header_lba
		sha256:            metadata_digest(mbr, primary_header, array, array, backup_header)!
	}
}

fn build_gpt_header(plan Plan, current u64, backup u64, entry_lba u64, array []u8) ![]u8 {
	mut header := []u8{len: sector_size}
	copy(mut header[..8], gpt_signature)
	put_u32_le(mut header, 8, 0x00010000)
	put_u32_le(mut header, 12, 92)
	put_u32_le(mut header, 20, 0)
	put_u64_le(mut header, 24, current)
	put_u64_le(mut header, 32, backup)
	put_u64_le(mut header, 40, plan.first_usable)
	put_u64_le(mut header, 48, plan.last_usable)
	disk_guid := decode_guid(plan.disk_guid)!
	copy(mut header[56..72], disk_guid)
	put_u64_le(mut header, 72, entry_lba)
	put_u32_le(mut header, 80, u32(plan.entry_count))
	put_u32_le(mut header, 84, u32(plan.entry_size))
	put_u32_le(mut header, 88, crc32(array))
	put_u32_le(mut header, 16, crc32(header[..92]))
	return header
}

fn verify_metadata(mut handle FileHandle, metadata BuiltMetadata) ! {
	verify_section(mut handle, 0, metadata.mbr, 'protective MBR')!
	verify_section(mut handle, sector_size, metadata.primary_header, 'primary GPT header')!
	verify_section(mut handle, metadata.primary_array_lba * sector_size, metadata.primary_array,
		'primary GPT array')!
	verify_section(mut handle, metadata.backup_array_lba * sector_size, metadata.backup_array,
		'backup GPT array')!
	verify_section(mut handle, metadata.backup_header_lba * sector_size, metadata.backup_header,
		'backup GPT header')!
	layout := parse_disk(mut handle)!
	if layout.metadata_sha256 != metadata.sha256 {
		return error('verified GPT metadata digest mismatch')
	}
}

fn verify_section(mut handle FileHandle, offset u64, expected []u8, label string) ! {
	stored := read_exact(mut handle, offset, expected.len)!
	if stored != expected {
		return error('${label} readback mismatch')
	}
}
