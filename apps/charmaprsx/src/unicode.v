// SPDX-License-Identifier: GPL-2.0-or-later
module main

import strconv
import strings

const max_code_point = u32(0x10ffff)
const max_range_items = 1024

// UnicodeRange is a useful browsing interval, not a complete Unicode database.
pub struct UnicodeRange {
pub:
	name  string
	start u32
	end   u32
}

// CodePointInfo contains verified scalar data and explicitly qualified names.
pub struct CodePointInfo {
pub:
	code        string
	value       u32
	character   string
	name        string
	name_source string
	block       string
	utf8        []u8
}

const unicode_ranges = [
	UnicodeRange{'Basic Latin', 0x0000, 0x007f},
	UnicodeRange{'Latin-1 Supplement', 0x0080, 0x00ff},
	UnicodeRange{'Latin Extended-A', 0x0100, 0x017f},
	UnicodeRange{'Greek and Coptic', 0x0370, 0x03ff},
	UnicodeRange{'Cyrillic', 0x0400, 0x04ff},
	UnicodeRange{'Cyrillic Supplement', 0x0500, 0x052f},
	UnicodeRange{'Hebrew', 0x0590, 0x05ff},
	UnicodeRange{'Arabic', 0x0600, 0x06ff},
	UnicodeRange{'Devanagari', 0x0900, 0x097f},
	UnicodeRange{'Thai', 0x0e00, 0x0e7f},
	UnicodeRange{'General Punctuation', 0x2000, 0x206f},
	UnicodeRange{'Currency Symbols', 0x20a0, 0x20cf},
	UnicodeRange{'Letterlike Symbols', 0x2100, 0x214f},
	UnicodeRange{'Number Forms', 0x2150, 0x218f},
	UnicodeRange{'Arrows', 0x2190, 0x21ff},
	UnicodeRange{'Mathematical Operators', 0x2200, 0x22ff},
	UnicodeRange{'Box Drawing', 0x2500, 0x257f},
	UnicodeRange{'Block Elements', 0x2580, 0x259f},
	UnicodeRange{'Geometric Shapes', 0x25a0, 0x25ff},
	UnicodeRange{'Miscellaneous Symbols', 0x2600, 0x26ff},
	UnicodeRange{'Dingbats', 0x2700, 0x27bf},
	UnicodeRange{'CJK Symbols and Punctuation', 0x3000, 0x303f},
	UnicodeRange{'Hiragana', 0x3040, 0x309f},
	UnicodeRange{'Katakana', 0x30a0, 0x30ff},
	UnicodeRange{'Hangul Syllables', 0xac00, 0xd7af},
	UnicodeRange{'Private Use Area', 0xe000, 0xf8ff},
	UnicodeRange{'CJK Unified Ideographs', 0xf900, 0xfaff},
	UnicodeRange{'Variation Selectors', 0xfe00, 0xfe0f},
	UnicodeRange{'Specials', 0xfff0, 0xffff},
	UnicodeRange{'Musical Symbols', 0x1d100, 0x1d1ff},
	UnicodeRange{'Mahjong Tiles', 0x1f000, 0x1f02f},
	UnicodeRange{'Domino Tiles', 0x1f030, 0x1f09f},
	UnicodeRange{'Miscellaneous Symbols and Pictographs', 0x1f300, 0x1f67f},
	UnicodeRange{'Transport and Map Symbols', 0x1f680, 0x1f6ff},
	UnicodeRange{'Supplemental Arrows-C', 0x1f800, 0x1f8ff},
	UnicodeRange{'Symbols and Pictographs Extended-A', 0x1fa70, 0x1faff},
]!

// useful_ranges returns the deterministic browsing range list.
pub fn useful_ranges() []UnicodeRange {
	return unicode_ranges[..].clone()
}

// parse_code_point accepts decimal, U+HEX, or 0xHEX input.
pub fn parse_code_point(text string) !u32 {
	original := text.trim_space()
	hex_mode := original.len >= 2
		&& (original[..2].to_lower() == 'u+' || original[..2].to_lower() == '0x')
	mut input := original
	if hex_mode {
		input = input[2..]
	}
	if input == '' {
		return error('code point is empty')
	}
	mut decimal := !hex_mode
	for character in input {
		if !(character >= `0` && character <= `9`) {
			decimal = false
		}
		if !((character >= `0` && character <= `9`)
			|| (character >= `a` && character <= `f`)
			|| (character >= `A` && character <= `F`)) {
			return error('code point must contain only decimal or hexadecimal digits')
		}
	}
	base := if hex_mode || !decimal { 16 } else { 10 }
	value := strconv.parse_uint(input, base, 32)!
	return validate_scalar(u32(value))!
}

// validate_scalar rejects surrogates and values beyond the Unicode maximum.
pub fn validate_scalar(value u32) !u32 {
	if value > max_code_point {
		return error('code point is greater than U+10FFFF')
	}
	if value >= 0xd800 && value <= 0xdfff {
		return error('surrogate code points are not Unicode scalar values')
	}
	return value
}

// format_code emits at least four uppercase hexadecimal digits.
pub fn format_code(value u32) !string {
	validate_scalar(value)!
	if value <= 0xffff {
		return 'U+${value:04X}'
	}
	return 'U+${value:X}'
}

// utf8_bytes encodes one validated scalar without external Unicode libraries.
pub fn utf8_bytes(value u32) ![]u8 {
	validate_scalar(value)!
	if value <= 0x7f {
		return [u8(value)]
	}
	if value <= 0x7ff {
		return [u8(0xc0 | (value >> 6)), u8(0x80 | (value & 0x3f))]
	}
	if value <= 0xffff {
		return [u8(0xe0 | (value >> 12)), u8(0x80 | ((value >> 6) & 0x3f)), u8(0x80 | (value & 0x3f))]
	}
	return [u8(0xf0 | (value >> 18)), u8(0x80 | ((value >> 12) & 0x3f)),
		u8(0x80 | ((value >> 6) & 0x3f)), u8(0x80 | (value & 0x3f))]
}

fn block_name(value u32) string {
	for range in unicode_ranges {
		if value >= range.start && value <= range.end {
			return range.name
		}
	}
	return 'Block metadata unavailable'
}

fn display_character(value u32) string {
	if value < 0x20 || (value >= 0x7f && value <= 0x9f) {
		return '<control>'
	}
	return rune(value).str()
}

// inspect returns scalar data, using an honest fallback when no curated name exists.
pub fn inspect(value u32) !CodePointInfo {
	scalar := validate_scalar(value)!
	name, available := curated_name(scalar)
	return CodePointInfo{
		code:        format_code(scalar)!
		value:       scalar
		character:   display_character(scalar)
		name:        name
		name_source: if available { 'curated' } else { 'unavailable' }
		block:       block_name(scalar)
		utf8:        utf8_bytes(scalar)!
	}
}

// range_infos enumerates a bounded inclusive scalar range.
pub fn range_infos(start u32, end u32) ![]CodePointInfo {
	validate_scalar(start)!
	validate_scalar(end)!
	if start > end {
		return error('range start must not exceed range end')
	}
	count := u64(end) - u64(start) + 1
	if count > max_range_items {
		return error('range exceeds the ${max_range_items} code-point limit')
	}
	mut infos := []CodePointInfo{}
	for index in 0 .. int(count) {
		infos << inspect(start + u32(index))!
	}
	return infos
}

// search_names searches only curated names and returns code-point order.
pub fn search_names(query string) ![]CodePointInfo {
	needle := query.trim_space().to_upper()
	if needle == '' {
		return error('search name must not be empty')
	}
	mut matches := []CodePointInfo{}
	for entry in curated_entries() {
		if (' ' + entry.name.to_upper()).contains(' ' + needle)
			&& (entry.name.to_upper().ends_with(' ' + needle)
			|| entry.name.to_upper().contains(' ' + needle + ' ')) {
			matches << inspect(entry.value)!
		}
	}
	for index in 1 .. matches.len {
		current := matches[index]
		mut position := index - 1
		for position >= 0 && matches[position].value > current.value {
			matches[position + 1] = matches[position]
			position--
		}
		matches[position + 1] = current
	}
	return matches
}

fn utf8_hex(bytes []u8) string {
	mut out := strings.new_builder(bytes.len * 3)
	for index, byte in bytes {
		if index > 0 {
			out.write_string(' ')
		}
		out.write_string('${byte:02X}')
	}
	return out.str()
}

// format_info renders detailed text for one inspected scalar.
pub fn format_info(info CodePointInfo) string {
	return '${info.code}\t${info.character}\nname=${info.name}\nname_source=${info.name_source}\nblock=${info.block}\nutf8=${utf8_hex(info.utf8)}\n'
}

// format_summary renders one compact text row.
pub fn format_summary(info CodePointInfo) string {
	return '${info.code}\t${info.character}\t${info.name}\t${info.name_source}\t${info.block}\n'
}
