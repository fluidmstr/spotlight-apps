// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

@[direct_array_access]
fn u16_le(data []u8, offset int) u16 {
	return u16(data[offset]) | (u16(data[offset + 1]) << 8)
}

@[direct_array_access]
fn u32_le(data []u8, offset int) u32 {
	return u32(data[offset]) | (u32(data[offset + 1]) << 8) | (u32(data[offset + 2]) << 16) | (u32(data[
		offset + 3]) << 24)
}

@[direct_array_access]
fn u64_le(data []u8, offset int) u64 {
	return u64(data[offset]) | (u64(data[offset + 1]) << 8) | (u64(data[offset + 2]) << 16) | (u64(data[
		offset + 3]) << 24) | (u64(data[offset + 4]) << 32) | (u64(data[offset + 5]) << 40) | (u64(data[
		offset + 6]) << 48) | (u64(data[offset + 7]) << 56)
}

@[direct_array_access]
fn put_u16_le(mut data []u8, offset int, value u16) {
	data[offset] = u8(value)
	data[offset + 1] = u8(value >> 8)
}

@[direct_array_access]
fn put_u32_le(mut data []u8, offset int, value u32) {
	data[offset] = u8(value)
	data[offset + 1] = u8(value >> 8)
	data[offset + 2] = u8(value >> 16)
	data[offset + 3] = u8(value >> 24)
}

@[direct_array_access]
fn put_u64_le(mut data []u8, offset int, value u64) {
	for index in 0 .. 8 {
		data[offset + index] = u8(value >> (index * 8))
	}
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

fn all_zero(data []u8) bool {
	for value in data {
		if value != 0 {
			return false
		}
	}
	return true
}

fn hex_nibble(value u8) !u8 {
	if value >= `0` && value <= `9` {
		return value - u8(`0`)
	}
	if value >= `a` && value <= `f` {
		return value - u8(`a`) + 10
	}
	return error('GUID must use lowercase hexadecimal digits')
}

fn decode_guid(text string) ![]u8 {
	if text.len != 36 || text[8] != `-` || text[13] != `-` || text[18] != `-` || text[23] != `-` {
		return error('invalid GUID text: ${text}')
	}
	compact := text[..8] + text[9..13] + text[14..18] + text[19..23] + text[24..36]
	mut pairs := []u8{len: 16}
	for index in 0 .. 16 {
		high := hex_nibble(compact[index * 2])!
		low := hex_nibble(compact[index * 2 + 1])!
		pairs[index] = (high << 4) | low
	}
	mut result := []u8{len: 16}
	result[0] = pairs[3]
	result[1] = pairs[2]
	result[2] = pairs[1]
	result[3] = pairs[0]
	result[4] = pairs[5]
	result[5] = pairs[4]
	result[6] = pairs[7]
	result[7] = pairs[6]
	for index in 8 .. 16 {
		result[index] = pairs[index]
	}
	if format_guid(result) != text {
		return error('GUID is not in canonical lowercase form')
	}
	return result
}

fn format_guid(data []u8) string {
	if data.len < 16 {
		return 'Unavailable'
	}
	return '${data[3]:02x}${data[2]:02x}${data[1]:02x}${data[0]:02x}-${data[5]:02x}${data[4]:02x}-${data[7]:02x}${data[6]:02x}-${data[8]:02x}${data[9]:02x}-${data[10]:02x}${data[11]:02x}${data[12]:02x}${data[13]:02x}${data[14]:02x}${data[15]:02x}'
}

fn decode_partition_name(data []u8) !string {
	if data.len != 72 {
		return error('partition name field is not 72 bytes')
	}
	mut result := ''
	mut terminated := false
	mut index := 0
	for index < 36 {
		unit := u16_le(data, index * 2)
		if unit == 0 {
			terminated = true
			for trailing in data[index * 2..] {
				if trailing != 0 {
					return error('partition name has data after its terminator')
				}
			}
			break
		}
		mut scalar := u32(unit)
		if unit >= 0xd800 && unit <= 0xdbff {
			if index + 1 >= 36 {
				return error('partition name has an unpaired UTF-16 surrogate')
			}
			low := u16_le(data, (index + 1) * 2)
			if low < 0xdc00 || low > 0xdfff {
				return error('partition name has an unpaired UTF-16 surrogate')
			}
			scalar = 0x10000 + ((u32(unit) - 0xd800) << 10) + (u32(low) - 0xdc00)
			index++
		} else if unit >= 0xdc00 && unit <= 0xdfff {
			return error('partition name has an unpaired UTF-16 surrogate')
		}
		if scalar < 0x20 || scalar == 0x7f {
			return error('partition name contains a control character')
		}
		result += rune(scalar).str()
		index++
	}
	if !terminated && result.len > 0 {
		return error('partition name is not null terminated')
	}
	return result
}

fn encode_partition_name(name string) ![]u8 {
	mut units := []u16{}
	for character in name.runes() {
		scalar := u32(character)
		if scalar < 0x20 || scalar == 0x7f {
			return error('partition name contains a control character')
		}
		if scalar <= 0xffff {
			units << u16(scalar)
		} else {
			adjusted := scalar - 0x10000
			units << u16(0xd800 + (adjusted >> 10))
			units << u16(0xdc00 + (adjusted & 0x3ff))
		}
	}
	if units.len >= 36 {
		return error('partition name exceeds 36 UTF-16 code units')
	}
	mut result := []u8{len: 72}
	for index, unit in units {
		put_u16_le(mut result, index * 2, unit)
	}
	return result
}

fn align_up(value u64, alignment u64) !u64 {
	if alignment == 0 || value > ~u64(0) - (alignment - 1) {
		return error('alignment overflow')
	}
	return ((value + alignment - 1) / alignment) * alignment
}
