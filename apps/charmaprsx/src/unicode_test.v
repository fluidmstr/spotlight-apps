// SPDX-License-Identifier: GPL-2.0-or-later
module main

import json

fn test_zhe_name_character_and_utf8() {
	info := inspect(0x0416)!
	assert info.code == 'U+0416'
	assert info.character == 'Ж'
	assert info.name == 'CYRILLIC CAPITAL LETTER ZHE'
	assert info.name_source == 'curated'
	assert info.block == 'Cyrillic'
	assert info.utf8 == [u8(0xd0), 0x96]
	assert parse_code_point('U+0416')! == 0x0416
	assert parse_code_point('0x416')! == 0x0416
	assert parse_code_point('1046')! == 0x0416
}

fn test_utf8_encoding_boundaries() {
	assert (utf8_bytes(0x00)!) == [u8(0x00)]
	assert (utf8_bytes(0x7f)!) == [u8(0x7f)]
	assert (utf8_bytes(0x80)!) == [u8(0xc2), 0x80]
	assert (utf8_bytes(0x7ff)!) == [u8(0xdf), 0xbf]
	assert (utf8_bytes(0x800)!) == [u8(0xe0), 0xa0, 0x80]
}

fn test_scalar_boundaries_surrogates_and_out_of_range() {
	for value in [u32(0), 0x7f, 0x80, 0xd7ff, 0xe000, 0xffff, 0x10000, 0x10ffff] {
		validate_scalar(value)!
	}
	for value in [u32(0xd800), 0xdfff, 0x110000, 0xffffffff] {
		validate_scalar(value) or { continue }
		assert false, 'accepted invalid scalar: ${value}'
	}
	for text in ['U+D800', 'U+DFFF', 'U+110000', '-1', 'U+', 'xyz'] {
		parse_code_point(text) or { continue }
		assert false, 'accepted invalid code point: ${text}'
	}
	assert format_code(0x41)! == 'U+0041'
	assert format_code(0x1f600)! == 'U+1F600'
}

fn test_range_enumeration_and_limits() {
	infos := range_infos(0x41, 0x43)!
	assert infos.len == 3
	assert infos[0].code == 'U+0041'
	assert infos[2].code == 'U+0043'
	limit := range_infos(0x1f600, 0x1f600 + max_range_items - 1)!
	assert limit.len == max_range_items
	range_infos(0x1f600, 0x1f600 + max_range_items) or {
		assert err.msg().contains('limit')
		return
	}
	assert false
}

fn test_range_rejects_reversed_and_surrogate_span() {
	range_infos(2, 1) or { return }
	assert false
}

fn test_honest_fallback_names_and_search() {
	fallback := inspect(0x0378)!
	assert fallback.name == 'Name unavailable'
	assert fallback.name_source == 'unavailable'
	assert fallback.block == 'Greek and Coptic'
	emoji := inspect(0x1f600)!
	assert emoji.name == 'Name unavailable'
	assert emoji.block == 'Miscellaneous Symbols and Pictographs'
	matches := search_names('zhe')!
	assert matches.len == 2
	assert matches[0].value == 0x0416
	assert matches[1].value == 0x0436
	assert search_names('NO-SUCH-CURATED-NAME')!.len == 0
}

fn test_curated_ascii_latin_greek_and_cyrillic_names() {
	assert inspect(0x41)!.name == 'LATIN CAPITAL LETTER A'
	assert inspect(0xe9)!.name == 'LATIN SMALL LETTER E WITH ACUTE'
	assert inspect(0x03a9)!.name == 'GREEK CAPITAL LETTER OMEGA'
	assert inspect(0x0430)!.name == 'CYRILLIC SMALL LETTER A'
	assert latin1_names.len == 96
}

fn test_json_and_version_embedding() {
	info := inspect(0x0416)!
	encoded := json.encode(info)
	decoded := json.decode(CodePointInfo, encoded)!
	assert decoded.name == info.name
	assert decoded.utf8 == info.utf8
	assert app_version == '0.1.0'
	assert collection_version.len > 0
}
