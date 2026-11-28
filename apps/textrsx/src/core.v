module main

import encoding.utf8
import os

enum Encoding {
	utf8
	utf16le
}

enum Newline {
	none
	lf
	crlf
	cr
}

struct Line {
mut:
	text   []rune
	ending Newline
}

struct Document {
mut:
	lines           []Line
	encoding        Encoding = .utf8
	bom             bool
	default_newline Newline = .lf
	path            string
}

// new_document creates an empty UTF-8 document without a BOM.
fn new_document(path string) Document {
	return Document{
		lines: [Line{}]
		path:  path
	}
}

// validate_path rejects every extension outside the Textrsx file contract.
fn validate_path(path string) ! {
	if path.len == 0 {
		return error('a file path is required')
	}
	extension := os.file_ext(path).to_lower()
	if extension !in ['.txt', '.md'] {
		return error('unsupported extension "${extension}"; expected .txt or .md')
	}
}

// load_document reads bytes without newline or encoding normalization.
fn load_document(path string) !Document {
	validate_path(path)!
	data := os.read_bytes(path)!
	return decode_document(data, path)
}

// decode_document detects the supported BOMs and retains every line terminator.
fn decode_document(data []u8, path string) !Document {
	mut encoding := Encoding.utf8
	mut bom := false
	mut payload := data.clone()
	if payload.len >= 3 && payload[0] == 0xef && payload[1] == 0xbb && payload[2] == 0xbf {
		bom = true
		payload = payload[3..].clone()
	} else if payload.len >= 2 && payload[0] == 0xff && payload[1] == 0xfe {
		encoding = .utf16le
		bom = true
		payload = payload[2..].clone()
	} else if payload.len >= 2 && payload[0] == 0xfe && payload[1] == 0xff {
		return error('UTF-16BE is unsupported; use UTF-8 or BOM-marked UTF-16LE')
	}
	text := if encoding == .utf8 {
		if !utf8.validate_str(payload.bytestr()) {
			return error('file is not valid UTF-8')
		}
		payload.bytestr()
	} else {
		decode_utf16le(payload)!
	}
	lines, default_newline := parse_lines(text)
	return Document{
		lines:           lines
		encoding:        encoding
		bom:             bom
		default_newline: default_newline
		path:            path
	}
}

fn decode_utf16le(data []u8) !string {
	if data.len % 2 != 0 {
		return error('UTF-16LE payload has an odd byte count')
	}
	mut units := []u16{cap: data.len / 2}
	for i := 0; i < data.len; i += 2 {
		units << u16(data[i]) | u16(data[i + 1]) << 8
	}
	mut result := []rune{}
	for i := 0; i < units.len; i++ {
		first := units[i]
		if first >= 0xd800 && first <= 0xdbff {
			if i + 1 >= units.len {
				return error('UTF-16LE ends with an unpaired high surrogate')
			}
			second := units[i + 1]
			if second < 0xdc00 || second > 0xdfff {
				return error('UTF-16LE contains an invalid surrogate pair')
			}
			codepoint := u32(0x10000 + ((u32(first) - 0xd800) << 10) + (u32(second) - 0xdc00))
			result << rune(codepoint)
			i++
		} else if first >= 0xdc00 && first <= 0xdfff {
			return error('UTF-16LE contains an unpaired low surrogate')
		} else {
			result << rune(first)
		}
	}
	return result.string()
}

fn parse_lines(text string) ([]Line, Newline) {
	mut lines := []Line{}
	mut current := []rune{}
	mut default_newline := Newline.lf
	mut found_newline := false
	runes := text.runes()
	for i := 0; i < runes.len; i++ {
		c := runes[i]
		if c !in [`\r`, `\n`] {
			current << c
			continue
		}
		ending := if c == `\r` {
			if i + 1 < runes.len && runes[i + 1] == `\n` {
				i++
				Newline.crlf
			} else {
				Newline.cr
			}
		} else {
			Newline.lf
		}
		if !found_newline {
			default_newline = ending
			found_newline = true
		}
		lines << Line{
			text:   current
			ending: ending
		}
		current = []rune{}
	}
	lines << Line{
		text:   current
		ending: .none
	}
	return lines, default_newline
}

// text returns the buffer with its exact per-line terminators.
fn (d &Document) text() string {
	mut result := ''
	for line in d.lines {
		result += line.text.string()
		result += newline_bytes(line.ending)
	}
	return result
}

// encode_bytes reconstructs the original BOM, encoding, and newline bytes.
fn (d &Document) encode_bytes() []u8 {
	mut result := []u8{}
	if d.bom {
		match d.encoding {
			.utf8 { result << [u8(0xef), 0xbb, 0xbf] }
			.utf16le { result << [u8(0xff), 0xfe] }
		}
	}
	for line in d.lines {
		if d.encoding == .utf8 {
			result << line.text.string().bytes()
		} else {
			append_utf16le(mut result, line.text.string().runes())
		}
		match line.ending {
			.none {}
			.lf { append_newline(mut result, d.encoding, .lf) }
			.crlf { append_newline(mut result, d.encoding, .crlf) }
			.cr { append_newline(mut result, d.encoding, .cr) }
		}
	}
	return result
}

fn append_utf16le(mut output []u8, runes []rune) {
	for r in runes {
		codepoint := u32(r)
		if codepoint <= 0xffff {
			output << u8(codepoint)
			output << u8(codepoint >> 8)
		} else {
			value := codepoint - 0x10000
			first := u16(0xd800 + (value >> 10))
			second := u16(0xdc00 + (value & 0x3ff))
			output << u8(first)
			output << u8(first >> 8)
			output << u8(second)
			output << u8(second >> 8)
		}
	}
}

fn append_newline(mut output []u8, encoding Encoding, ending Newline) {
	if encoding == .utf8 {
		match ending {
			.lf {
				output << `\n`
			}
			.crlf {
				output << `\r`
				output << `\n`
			}
			.cr {
				output << `\r`
			}
			.none {}
		}

		return
	}
	match ending {
		.lf { append_utf16le(mut output, [`\n`]) }
		.crlf { append_utf16le(mut output, [`\r`, `\n`]) }
		.cr { append_utf16le(mut output, [`\r`]) }
		.none {}
	}
}

// newline_label reports mixed files honestly instead of normalizing them.
fn (d &Document) newline_label() string {
	mut lf := false
	mut crlf := false
	mut cr := false
	for line in d.lines {
		match line.ending {
			.lf { lf = true }
			.crlf { crlf = true }
			.cr { cr = true }
			.none {}
		}
	}
	if crlf && !lf && !cr {
		return 'CRLF'
	}
	if cr && !lf && !crlf {
		return 'CR'
	}
	if (lf && crlf) || (lf && cr) || (crlf && cr) {
		return 'Mixed'
	}
	return if lf { 'LF' } else { d.default_newline.as_string() }
}

fn (n Newline) as_string() string {
	return match n {
		.none { '' }
		.lf { 'LF' }
		.crlf { 'CRLF' }
		.cr { 'CR' }
	}
}

fn newline_bytes(n Newline) string {
	return match n {
		.none { '' }
		.lf { '\n' }
		.crlf { '\r\n' }
		.cr { '\r' }
	}
}
