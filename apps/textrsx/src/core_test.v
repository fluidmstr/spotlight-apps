module main

import os

struct TextFixture {
	bytes    []u8
	text     string
	encoding Encoding
	bom      bool
	newline  Newline
}

fn append_bytes(mut output []u8, values []u8) {
	for value in values {
		output << value
	}
}

fn utf16le_reference(text string, bom bool) []u8 {
	mut output := []u8{}
	if bom {
		append_bytes(mut output, [u8(0xff), 0xfe])
	}
	for r in text.runes() {
		value := u32(r)
		if value <= 0xffff {
			output << u8(value)
			output << u8(value >> 8)
		} else {
			offset := value - 0x10000
			first := u16(0xd800 + (offset >> 10))
			second := u16(0xdc00 + (offset & 0x3ff))
			output << u8(first)
			output << u8(first >> 8)
			output << u8(second)
			output << u8(second >> 8)
		}
	}
	return output
}

fn make_test_directory(name string) !string {
	path := os.join_path(os.dir(@FILE), '..', 'build', 'test-tmp', name)
	if os.exists(path) {
		os.rmdir_all(path)!
	}
	os.mkdir_all(path)!
	return path
}

fn test_encoding_and_newline_round_trip() {
	utf8_text := 'hé😀\r\nnext\nlast'
	utf8_bytes := utf8_text.bytes()
	mut utf8_bom := [u8(0xef), 0xbb, 0xbf]
	append_bytes(mut utf8_bom, utf8_bytes)
	fixtures := [
		TextFixture{
			bytes:    utf8_bytes
			text:     utf8_text
			encoding: .utf8
			newline:  .crlf
		},
		TextFixture{
			bytes:    utf8_bom
			text:     utf8_text
			encoding: .utf8
			bom:      true
			newline:  .crlf
		},
		TextFixture{
			bytes:    utf16le_reference(utf8_text, true)
			text:     utf8_text
			encoding: .utf16le
			bom:      true
			newline:  .crlf
		},
		TextFixture{
			bytes:    'line\n'.bytes()
			text:     'line\n'
			encoding: .utf8
			newline:  .lf
		},
		TextFixture{
			bytes:    'line'.bytes()
			text:     'line'
			encoding: .utf8
			newline:  .lf
		},
		TextFixture{
			bytes:    '\n'.bytes()
			text:     '\n'
			encoding: .utf8
			newline:  .lf
		},
		TextFixture{
			bytes:    []u8{}
			text:     ''
			encoding: .utf8
			newline:  .lf
		},
	]
	for fixture in fixtures {
		document := decode_document(fixture.bytes, 'fixture.md')!
		assert document.text() == fixture.text
		assert document.encoding == fixture.encoding
		assert document.bom == fixture.bom
		assert document.default_newline == fixture.newline
		assert document.encode_bytes() == fixture.bytes
	}
}

fn test_save_preserves_utf16_bom_mixed_endings_and_final_newline() {
	dir := make_test_directory('save-preservation')!
	path := os.join_path(dir, 'unicode.MD')
	original := 'hé\r\nx\nlast'
	os.write_file_array(path, utf16le_reference(original, true))!
	mut editor := editor_from_document(load_document(path)!)
	editor.move_to(1, 1)
	editor.insert_rune(`😀`)
	editor.save_current()!
	saved := os.read_bytes(path)!
	assert saved == utf16le_reference('hé\r\nx😀\nlast', true)
	assert !editor.modified
}

fn test_invalid_encodings_are_rejected() {
	decode_document([u8(0xff), 0xfe, 0x61], 'bad.txt') or {
		assert err.msg().contains('odd byte count')
		return
	}
	assert false, 'odd UTF-16LE payload was accepted'

	decode_document([u8(0xff), 0xfe, 0x00, 0xd8], 'bad.txt') or {
		assert err.msg().contains('unpaired high surrogate')
		return
	}
	assert false, 'unpaired UTF-16LE surrogate was accepted'

	decode_document([u8(0xfe), 0xff, 0x00, 0x61], 'bad.txt') or {
		assert err.msg().contains('UTF-16BE')
		return
	}
	assert false, 'UTF-16BE was accepted'

	decode_document([u8(0xc3), 0x28], 'bad.txt') or {
		assert err.msg().contains('valid UTF-8')
		return
	}
	assert false, 'invalid UTF-8 was accepted'
}

fn test_unsupported_extension_never_changes_content() {
	dir := make_test_directory('unsupported-extension')!
	path := os.join_path(dir, 'notes.bin')
	original := [u8(0x00), 0xff, 0x41, 0x0a]
	os.write_file_array(path, original)!
	mut editor := editor_from_document(new_document(path))
	editor.insert_text('must not be written')
	editor.save_to(path) or { assert err.msg().contains('unsupported extension') }
	assert editor.modified
	assert os.read_bytes(path)! == original
	load_document(path) or {
		assert err.msg().contains('unsupported extension')
		return
	}
	assert false, 'unsupported file was opened'
}
