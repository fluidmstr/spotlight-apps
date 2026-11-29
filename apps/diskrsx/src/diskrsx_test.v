// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

fn put_u32_le(mut data []u8, offset int, value u32) {
	data[offset] = u8(value)
	data[offset + 1] = u8(value >> 8)
	data[offset + 2] = u8(value >> 16)
	data[offset + 3] = u8(value >> 24)
}

fn put_u64_le(mut data []u8, offset int, value u64) {
	for index in 0 .. 8 {
		data[offset + index] = u8(value >> (index * 8))
	}
}

fn crc32_bytes(data []u8) u32 {
	return crc32(data)
}

fn write_image(path string, data []u8) {
	os.write_bytes(path, data) or { panic(err) }
}

fn test_mbr_and_fat32_read_only_inspection() {
	path := os.join_path(os.temp_dir(), 'diskrsx-mbr-${os.getpid()}.img')
	mut data := []u8{len: 33 * sector_size}
	data[510] = 0x55
	data[511] = 0xaa
	data[446 + 4] = 0x0c
	put_u32_le(mut data, 446 + 8, 1)
	put_u32_le(mut data, 446 + 12, 32)
	// FAT32 BPB in partition 1.
	base := sector_size
	data[base + 11] = 0x00
	data[base + 12] = 0x02
	data[base + 13] = 1
	data[base + 14] = 1
	data[base + 15] = 0
	data[base + 16] = 2
	data[base + 19] = 32
	data[base + 20] = 0
	data[base + 36] = 1
	data[base + 37] = 0
	data[base + 38] = 0
	data[base + 39] = 0
	for index in 0 .. 11 {
		data[base + 71 + index] = ` `
	}
	copy(mut data[base + 71..base + 82], 'TESTVOL    '.bytes())
	data[base + 510] = 0x55
	data[base + 511] = 0xaa
	// FAT entries: reserved first two, remaining data clusters are free.
	put_u32_le(mut data, base + sector_size + 0, 0x0ffffff8)
	put_u32_le(mut data, base + sector_size + 4, 0xffffffff)
	write_image(path, data)
	before := os.read_bytes(path) or { panic(err) }
	report := inspect_image(path) or { panic(err) }
	after := os.read_bytes(path) or { panic(err) }
	assert before == after
	assert report.scheme == 'mbr'
	assert report.mbr_partitions.len == 1
	assert report.mbr_partitions[0].type_code == 0x0c
	assert report.mbr_partitions[0].start_lba == 1
	assert report.mbr_partitions[0].sectors == 32
	info := report.fat32 or { panic('FAT32 unavailable') }
	assert info.bytes_per_sector == 512
	assert info.sectors_per_cluster == 1
	assert info.reserved_sectors == 1
	assert info.fat_count == 2
	assert info.total_sectors == 32
	assert info.data_clusters == 29
	assert info.free_clusters == 29
	assert info.estimated_free_bytes == 29 * 512
	assert info.volume_label == 'TESTVOL'
	os.rm(path) or {}
}

fn test_gpt_crc_validation_and_no_write() {
	path := os.join_path(os.temp_dir(), 'diskrsx-gpt-${os.getpid()}.img')
	mut data := []u8{len: 8 * sector_size}
	// Protective MBR.
	data[510] = 0x55
	data[511] = 0xaa
	data[446 + 4] = 0xee
	put_u32_le(mut data, 446 + 8, 1)
	put_u32_le(mut data, 446 + 12, 7)
	// Primary header.
	copy(mut data[sector_size..sector_size + 8], 'EFI PART'.bytes())
	put_u32_le(mut data, sector_size + 8, 0x00010000)
	put_u32_le(mut data, sector_size + 12, 92)
	put_u64_le(mut data, sector_size + 24, 1)
	put_u64_le(mut data, sector_size + 32, 7)
	put_u64_le(mut data, sector_size + 40, 3)
	put_u64_le(mut data, sector_size + 48, 5)
	for index in 0 .. 16 {
		data[sector_size + 56 + index] = u8(index + 1)
	}
	put_u64_le(mut data, sector_size + 72, 2)
	put_u32_le(mut data, sector_size + 80, 1)
	put_u32_le(mut data, sector_size + 84, 128)
	// Primary array.
	for index in 0 .. 16 {
		data[2 * sector_size + index] = u8(0x11 + index)
		data[2 * sector_size + 16 + index] = u8(0x21 + index)
	}
	put_u64_le(mut data, 2 * sector_size + 32, 3)
	put_u64_le(mut data, 2 * sector_size + 40, 5)
	array_crc := crc32(data[2 * sector_size..2 * sector_size + 128])
	put_u32_le(mut data, sector_size + 88, array_crc)
	put_u32_le(mut data, sector_size + 16, crc32(data[sector_size..sector_size + 92]))
	// Backup array and header.
	copy(mut data[6 * sector_size..6 * sector_size + 128], data[2 * sector_size..2 * sector_size +
		128])
	copy(mut data[7 * sector_size..7 * sector_size + sector_size], data[sector_size..sector_size +
		sector_size])
	put_u64_le(mut data, 7 * sector_size + 24, 7)
	put_u64_le(mut data, 7 * sector_size + 32, 1)
	put_u64_le(mut data, 7 * sector_size + 72, 6)
	for index in 16 .. 20 {
		data[7 * sector_size + index] = 0
	}
	put_u32_le(mut data, 7 * sector_size + 16, crc32(data[7 * sector_size..7 * sector_size + 92]))
	write_image(path, data)
	before := os.read_bytes(path) or { panic(err) }
	report := inspect_image(path) or { panic(err) }
	after := os.read_bytes(path) or { panic(err) }
	assert before == after
	assert report.scheme == 'gpt', report.gpt_error
	assert report.gpt_valid
	assert report.disk_guid != 'Unavailable'
	assert report.partitions.len == 1
	assert report.partitions[0].start_lba == 3
	assert report.partitions[0].end_lba == 5
	// Corrupt the primary header CRC and ensure it is reported as invalid.
	data[sector_size + 16] ^= 0xff
	write_image(path, data)
	corrupt_report := inspect_image(path) or { panic(err) }
	assert !corrupt_report.gpt_valid
	assert corrupt_report.scheme == 'invalid-gpt'
	assert corrupt_report.gpt_error.contains('CRC32')
	os.rm(path) or {}
}

fn test_truncated_image_is_rejected() {
	path := os.join_path(os.temp_dir(), 'diskrsx-short-${os.getpid()}.img')
	os.write_bytes(path, []u8{len: 511}) or { panic(err) }
	inspect_image(path) or {
		assert err.msg().contains('sector aligned')
		os.rm(path) or {}
		return
	}
	assert false, 'truncated image was accepted'
	os.rm(path) or {}
}

fn test_mbr_only_image_is_detected() {
	path := os.join_path(os.temp_dir(), 'diskrsx-mbr-only-${os.getpid()}.img')
	mut data := []u8{len: 2 * sector_size}
	data[510] = 0x55
	data[511] = 0xaa
	data[446 + 4] = 0x07
	put_u32_le(mut data, 446 + 8, 1)
	put_u32_le(mut data, 446 + 12, 1)
	write_image(path, data)
	report := inspect_image(path) or { panic(err) }
	assert report.scheme == 'mbr'
	assert report.mbr_partitions.len == 1
	assert report.mbr_partitions[0].type_code == 0x07
	os.rm(path) or {}
}
