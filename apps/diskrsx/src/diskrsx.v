// SPDX-License-Identifier: GPL-2.0-or-later
module main

import json
import os

const sector_size = 512

pub struct MbrPartitionInfo {
pub:
	index     int
	type_code u8
	bootable  bool
	start_lba u64
	sectors   u64
}

pub struct GptPartitionInfo {
pub:
	index       int
	type_guid   string
	unique_guid string
	start_lba   u64
	end_lba     u64
	name        string
	attributes  u64
}

pub struct Fat32Info {
pub:
	bytes_per_sector     int
	sectors_per_cluster  int
	reserved_sectors     int
	fat_count            int
	total_sectors        u64
	fat_size_sectors     u64
	data_clusters        u64
	free_clusters        u64
	estimated_free_bytes u64
	volume_label         string
}

pub struct DiskReport {
pub mut:
	image          string
	image_size     u64
	scheme         string
	mbr_signature  bool
	mbr_partitions []MbrPartitionInfo
	gpt_valid      bool
	gpt_error      string
	disk_guid      string
	first_usable   u64
	last_usable    u64
	partitions     []GptPartitionInfo
	fat32          ?Fat32Info
	unavailable    []string
}

fn u16_le(data []u8, offset int) u16 {
	return u16(data[offset]) | (u16(data[offset + 1]) << 8)
}

fn u32_le(data []u8, offset int) u32 {
	return u32(data[offset]) | (u32(data[offset + 1]) << 8) | (u32(data[offset + 2]) << 16) | (u32(data[
		offset + 3]) << 24)
}

fn u64_le(data []u8, offset int) u64 {
	return u64(data[offset]) | (u64(data[offset + 1]) << 8) | (u64(data[offset + 2]) << 16) | (u64(data[
		offset + 3]) << 24) | (u64(data[offset + 4]) << 32) | (u64(data[offset + 5]) << 40) | (u64(data[
		offset + 6]) << 48) | (u64(data[offset + 7]) << 56)
}

fn crc32(data []u8) u32 {
	mut crc := u32(0xffffffff)
	for value in data {
		crc ^= u32(value)
		for _ in 0 .. 8 {
			mask := u32(0) - (crc & 1)
			crc = (crc >> 1) ^ (0xedb88320 & mask)
		}
	}
	return ~crc
}

fn read_sector(data []u8, lba u64) ![]u8 {
	offset := int(lba * sector_size)
	if offset < 0 || offset + sector_size > data.len {
		return error('sector ${lba} is outside the image')
	}
	return data[offset..offset + sector_size].clone()
}

fn guid_text(data []u8) string {
	if data.len < 16 {
		return 'Unavailable'
	}
	mut hex := []u8{cap: 32}
	for value in data[..16] {
		hex << '${value:02x}'.bytes()
	}
	return '${hex[..4].bytestr()}-${hex[4..6].bytestr()}-${hex[6..8].bytestr()}-${hex[8..10].bytestr()}-${hex[10..].bytestr()}'
}

fn decode_utf16_name(data []u8) string {
	mut result := ''
	mut index := 0
	for index + 1 < data.len {
		unit := u16_le(data, index)
		if unit == 0 {
			break
		}
		result += rune(unit).str()
		index += 2
	}
	return result.trim_space()
}

fn parse_mbr_partitions(data []u8, total_lbas u64) ![]MbrPartitionInfo {
	if data.len < sector_size {
		return error('image is smaller than one sector')
	}
	if u16_le(data, 510) != 0xaa55 {
		return error('MBR signature is missing')
	}
	mut partitions := []MbrPartitionInfo{}
	for index in 0 .. 4 {
		offset := 446 + index * 16
		entry := data[offset..offset + 16]
		if entry[0] != 0 && entry[0] != 0x80 {
			return error('MBR entry ${index} has an invalid boot flag')
		}
		if entry[4] == 0 {
			continue
		}
		start := u32_le(entry, 8)
		sectors := u32_le(entry, 12)
		if start == 0 || sectors == 0 {
			return error('MBR entry ${index} has an empty range')
		}
		if u64(start) + u64(sectors) > total_lbas {
			return error('MBR entry ${index} extends beyond the image')
		}
		partitions << MbrPartitionInfo{
			index:     index
			type_code: entry[4]
			bootable:  entry[0] == 0x80
			start_lba: u64(start)
			sectors:   u64(sectors)
		}
	}
	return partitions
}

fn parse_gpt(data []u8) !(string, []GptPartitionInfo, string, u64, u64) {
	total_lbas := u64(data.len) / sector_size
	if total_lbas < 4 {
		return error('image is too small for GPT')
	}
	primary_sector := read_sector(data, 1)!
	if primary_sector[..8] != 'EFI PART'.bytes() {
		return error('GPT signature is missing')
	}
	header_size := int(u32_le(primary_sector, 12))
	if header_size < 92 || header_size > sector_size {
		return error('GPT header size is invalid')
	}
	stored_crc := u32_le(primary_sector, 16)
	mut crc_input := primary_sector[..header_size].clone()
	for index in 16 .. 20 {
		crc_input[index] = 0
	}
	if crc32(crc_input) != stored_crc {
		return error('primary GPT header CRC32 mismatch')
	}
	entry_lba := u64_le(primary_sector, 72)
	entry_count := int(u32_le(primary_sector, 80))
	entry_size := int(u32_le(primary_sector, 84))
	array_crc := u32_le(primary_sector, 88)
	array_bytes := entry_count * entry_size
	if entry_count < 1 || entry_size < 128 || entry_size % 8 != 0 || array_bytes > 1024 * 1024 {
		return error('GPT partition array geometry is invalid')
	}
	array_offset := int(entry_lba * sector_size)
	if array_offset < 0 || array_offset + array_bytes > data.len {
		return error('GPT partition array is outside the image')
	}
	array := data[array_offset..array_offset + array_bytes]
	if crc32(array) != array_crc {
		return error('primary GPT partition-array CRC32 mismatch')
	}
	backup_lba := u64_le(primary_sector, 32)
	if backup_lba >= total_lbas {
		return error('GPT backup LBA is outside the image')
	}
	backup_sector := read_sector(data, backup_lba)!
	if backup_sector[..8] != 'EFI PART'.bytes() {
		return error('backup GPT signature is missing')
	}
	backup_size := int(u32_le(backup_sector, 12))
	if backup_size < 92 || backup_size > sector_size {
		return error('backup GPT header size is invalid')
	}
	backup_stored_crc := u32_le(backup_sector, 16)
	mut backup_crc_input := backup_sector[..backup_size].clone()
	for index in 16 .. 20 {
		backup_crc_input[index] = 0
	}
	if crc32(backup_crc_input) != backup_stored_crc {
		return error('backup GPT header CRC32 mismatch: stored=${backup_stored_crc} computed=${crc32(backup_crc_input)}')
	}
	backup_entry_lba := u64_le(backup_sector, 72)
	backup_entry_count := int(u32_le(backup_sector, 80))
	backup_entry_size := int(u32_le(backup_sector, 84))
	backup_array_crc := u32_le(backup_sector, 88)
	array_sectors := (u64(array_bytes) + sector_size - 1) / sector_size
	backup_array_lba := total_lbas - 1 - array_sectors
	if backup_entry_lba != backup_array_lba || backup_entry_count != entry_count
		|| backup_entry_size != entry_size || backup_array_crc != array_crc {
		return error('backup GPT geometry differs: primary entry_lba=${entry_lba} count=${entry_count} size=${entry_size} array_crc=${array_crc}; backup entry_lba=${backup_entry_lba} count=${backup_entry_count} size=${backup_entry_size} array_crc=${backup_array_crc} array_sectors=${array_sectors} backup_array_lba=${backup_array_lba}')
	}
	mut partitions := []GptPartitionInfo{}
	for index in 0 .. entry_count {
		offset := index * entry_size
		entry := array[offset..offset + entry_size]
		mut all_zero := true
		for byte in entry {
			if byte != 0 {
				all_zero = false
				break
			}
		}
		if all_zero {
			continue
		}
		partitions << GptPartitionInfo{
			index:       index
			type_guid:   guid_text(entry[..16])
			unique_guid: guid_text(entry[16..32])
			start_lba:   u64_le(entry, 32)
			end_lba:     u64_le(entry, 40)
			name:        decode_utf16_name(entry[56..128])
			attributes:  u64_le(entry, 48)
		}
	}
	return guid_text(primary_sector[56..72]), partitions, '', u64_le(primary_sector, 40), u64_le(primary_sector,
		48)
}

fn fat32_info(data []u8, offset int) ?Fat32Info {
	if offset + 512 > data.len {
		return none
	}
	sector := data[offset..offset + 512]
	if u16_le(sector, 510) != 0xaa55 {
		return none
	}
	bytes_per_sector := int(u16_le(sector, 11))
	sectors_per_cluster := int(sector[13])
	reserved_sectors := int(u16_le(sector, 14))
	fat_count := int(sector[16])
	total_sectors_16 := int(u16_le(sector, 19))
	fat_size_16 := int(u16_le(sector, 22))
	total_sectors_32 := u32_le(sector, 32)
	fat_size_32 := u32_le(sector, 36)
	if bytes_per_sector !in [512, 1024, 2048, 4096] || sectors_per_cluster == 0
		|| sectors_per_cluster > 128 || (sectors_per_cluster & (sectors_per_cluster - 1)) != 0
		|| reserved_sectors == 0 || fat_count == 0 || fat_count > 4 {
		return none
	}
	total_sectors := if total_sectors_16 != 0 {
		u64(total_sectors_16)
	} else {
		u64(total_sectors_32)
	}
	fat_size := if fat_size_16 != 0 { u64(fat_size_16) } else { u64(fat_size_32) }
	if total_sectors == 0 || fat_size == 0 {
		return none
	}
	data_start_sector := u64(reserved_sectors) + u64(fat_count) * fat_size
	if data_start_sector >= total_sectors {
		return none
	}
	data_clusters := (total_sectors - data_start_sector) / u64(sectors_per_cluster)
	if data_clusters == 0 {
		return none
	}
	mut free_clusters := u64(0)
	fat_offset := offset + reserved_sectors * bytes_per_sector
	fat_bytes := int(fat_size * u64(bytes_per_sector))
	if fat_offset + fat_bytes <= data.len {
		for cluster in 2 .. int(data_clusters) + 2 {
			entry_offset := fat_offset + cluster * 4
			if entry_offset + 4 > data.len {
				break
			}
			if (u32_le(data, entry_offset) & 0x0fffffff) == 0 {
				free_clusters++
			}
		}
	}
	mut label_bytes := sector[71..82]
	for index in 0 .. label_bytes.len {
		if label_bytes[index] == 0 {
			label_bytes = label_bytes[..index]
			break
		}
	}
	label := label_bytes.bytestr().trim_space()
	return Fat32Info{
		bytes_per_sector:     bytes_per_sector
		sectors_per_cluster:  sectors_per_cluster
		reserved_sectors:     reserved_sectors
		fat_count:            fat_count
		total_sectors:        total_sectors
		fat_size_sectors:     fat_size
		data_clusters:        data_clusters
		free_clusters:        free_clusters
		estimated_free_bytes: free_clusters * u64(sectors_per_cluster) * u64(bytes_per_sector)
		volume_label:         if label == '' { 'Unavailable' } else { label }
	}
}

fn inspect_image(path string) !DiskReport {
	data := os.read_bytes(path)!
	if data.len == 0 {
		return error('image is empty')
	}
	if data.len % sector_size != 0 {
		return error('image size is not sector aligned')
	}
	total_lbas := u64(data.len) / sector_size
	mbr_partitions := parse_mbr_partitions(data, total_lbas) or { []MbrPartitionInfo{} }
	mbr_signature := u16_le(data, 510) == 0xaa55
	mut report := DiskReport{
		image:          path
		image_size:     u64(data.len)
		mbr_signature:  mbr_signature
		mbr_partitions: mbr_partitions
		unavailable:    []string{}
	}
	if disk_guid, partitions, _, first, last := parse_gpt(data) {
		report.scheme = 'gpt'
		report.gpt_valid = true
		report.disk_guid = disk_guid
		report.first_usable = first
		report.last_usable = last
		report.partitions = partitions
	} else {
		if err.msg().contains('signature is missing') || err.msg().contains('too small for GPT') {
			report.scheme = if mbr_signature { 'mbr' } else { 'unknown' }
			report.gpt_error = err.msg()
		} else {
			report.scheme = 'invalid-gpt'
			report.gpt_error = err.msg()
		}
	}
	if report.scheme == 'mbr-or-raw' && mbr_partitions.len == 0 && !mbr_signature {
		report.scheme = 'unknown'
	}
	// Try FAT32 BPB in the image itself and in each MBR/GPT partition.
	if info := fat32_info(data, 0) {
		report.fat32 = info
	} else {
		for partition in mbr_partitions {
			if info := fat32_info(data, int(partition.start_lba * sector_size)) {
				report.fat32 = info
				break
			}
		}
		if report.fat32 == none {
			for partition in report.partitions {
				if info := fat32_info(data, int(partition.start_lba * sector_size)) {
					report.fat32 = info
					break
				}
			}
		}
	}
	if report.fat32 == none {
		report.unavailable << 'FAT32 geometry and free-space estimate'
	}
	if report.scheme != 'gpt' {
		report.unavailable << 'GPT CRC validation'
	}
	return report
}

fn format_text(report DiskReport) string {
	mut out := 'Image: ${report.image}\nImage size: ${report.image_size} bytes\nScheme: ${report.scheme}\n'
	if report.mbr_signature {
		out += 'MBR signature: valid\n'
	} else {
		out += 'MBR signature: missing\n'
	}
	if report.mbr_partitions.len > 0 {
		out += 'MBR partitions:\n'
		for partition in report.mbr_partitions {
			out += '  ${partition.index}: type=0x${partition.type_code:02x} bootable=${partition.bootable} start=${partition.start_lba} sectors=${partition.sectors}\n'
		}
	} else {
		out += 'MBR partitions: none\n'
	}
	if report.scheme == 'gpt' {
		out += 'Disk GUID: ${report.disk_guid}\nUsable LBAs: ${report.first_usable}..${report.last_usable}\nGPT partitions:\n'
		for partition in report.partitions {
			out += '  ${partition.index}: ${partition.name}\n    type=${partition.type_guid}\n    unique=${partition.unique_guid}\n    start=${partition.start_lba} end=${partition.end_lba} attributes=0x${partition.attributes:016x}\n'
		}
	} else if report.gpt_error != '' {
		out += 'GPT: ${report.gpt_error}\n'
	}
	if info := report.fat32 {
		out += 'FAT32:\n'
		out += '  bytes/sector=${info.bytes_per_sector}\n'
		out += '  sectors/cluster=${info.sectors_per_cluster}\n'
		out += '  reserved sectors=${info.reserved_sectors}\n'
		out += '  FAT count=${info.fat_count}\n'
		out += '  total sectors=${info.total_sectors}\n'
		out += '  FAT size sectors=${info.fat_size_sectors}\n'
		out += '  data clusters=${info.data_clusters}\n'
		out += '  estimated free clusters=${info.free_clusters}\n'
		out += '  estimated free bytes=${info.estimated_free_bytes}\n'
		out += '  volume label=${info.volume_label}\n'
	} else {
		out += 'FAT32: Unavailable\n'
	}
	if report.unavailable.len > 0 {
		out += 'Unavailable:\n'
		for item in report.unavailable {
			out += '  - ${item}\n'
		}
	}
	return out
}

fn run(args []string) int {
	if args.len == 1 && (args[0] == '--help' || args[0] == '-h') {
		print('Diskrsx ${app_version} - read-only disk and volume diagnostics\n' +
			'Usage: diskrsx inspect IMAGE [--json]\n' + 'Global options: --help, --version\n' +
			'No partition, format, repair, cleanup, or write commands are provided.\n')
		return 0
	}
	if args.len == 1 && args[0] == '--version' {
		println('diskrsx ${app_version} (collection ${collection_version})')
		return 0
	}
	if args.len == 0 || args[0] != 'inspect' {
		eprintln('diskrsx: inspect IMAGE [--json] is required')
		eprintln("Try 'diskrsx --help' for usage.")
		return 2
	}
	mut json_output := false
	mut image := ''
	mut i := 1
	for i < args.len {
		if args[i] == '--json' {
			json_output = true
			i++
			continue
		}
		if image == '' {
			image = args[i]
			i++
			continue
		}
		eprintln('diskrsx: unexpected argument: ${args[i]}')
		eprintln("Try 'diskrsx --help' for usage.")
		return 2
	}
	if image == '' {
		eprintln('diskrsx: inspect requires an image path')
		eprintln("Try 'diskrsx --help' for usage.")
		return 2
	}
	report := inspect_image(image) or {
		eprintln('diskrsx: ${err.msg()}')
		return 1
	}
	if json_output {
		println(json.encode(report))
	} else {
		print(format_text(report))
	}
	return 0
}

fn main() {
	exit(run(os.args[1..]))
}
