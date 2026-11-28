module main

import os

fn make_test_directory(name string) !string {
	path := os.join_path(os.dir(@FILE), '..', 'build', 'test-tmp', name)
	if os.exists(path) {
		os.rmdir_all(path)!
	}
	os.mkdir_all(path)!
	return path
}

fn test_unicode_editing_and_line_endings() {
	mut editor := editor_from_document(decode_document('a😀b\r\ncd'.bytes(), 'edit.txt')!)
	editor.insert_rune(`é`)
	assert editor.document.text() == 'éa😀b\r\ncd'
	editor.move_to(0, 2)
	editor.insert_rune(`界`)
	assert editor.document.text() == 'éa界😀b\r\ncd'
	editor.backspace()
	assert editor.document.text() == 'éa😀b\r\ncd'
	editor.delete()
	assert editor.document.text() == 'éab\r\ncd'
	editor.move_home()
	editor.delete()
	assert editor.document.text() == 'ab\r\ncd'
	editor.move_end()
	editor.insert_rune(`\t`)
	editor.insert_line_break(editor.document.default_newline)
	editor.insert_rune(`界`)
	assert editor.document.text() == 'ab\t\r\n界\r\ncd'
	assert editor.document.lines[0].ending == .crlf
	assert editor.document.lines[1].ending == .crlf
	assert editor.document.lines[2].ending == .none
	assert editor.row == 1
	assert editor.col == 1
}

fn test_enter_preserves_crlf_and_final_newline_state() {
	mut editor := editor_from_document(decode_document('abcd\r\nnext'.bytes(), 'split.txt')!)
	editor.move_to(0, 2)
	editor.insert_line_break(editor.document.default_newline)
	assert editor.document.text() == 'ab\r\ncd\r\nnext'
	assert editor.document.lines[2].ending == .none
	assert editor.document.encode_bytes() == 'ab\r\ncd\r\nnext'.bytes()
}

fn test_backspace_and_delete_join_lines() {
	mut editor := editor_from_document(decode_document('ab\r\ncd\n'.bytes(), 'join.txt')!)
	editor.move_to(1, 0)
	editor.backspace()
	assert editor.document.text() == 'abcd\n'
	editor.move_to(1, 0)
	editor.backspace()
	assert editor.document.text() == 'abcd'

	editor = editor_from_document(decode_document('ab\r\ncd\n'.bytes(), 'join.txt')!)
	editor.move_to(0, 2)
	editor.delete()
	assert editor.document.text() == 'abcd\n'
}

fn test_arrow_navigation_uses_unicode_columns_and_preferred_column() {
	mut editor := editor_from_document(decode_document('long\nx\n界z'.bytes(), 'move.txt')!)
	editor.move_to(0, 4)
	editor.move_down()
	assert editor.row == 1 && editor.col == 1
	editor.move_down()
	assert editor.row == 2 && editor.col == 2
	editor.move_right()
	assert editor.col == 2
	editor.move_left()
	assert editor.col == 1
	editor.move_up()
	assert editor.row == 1 && editor.col == 1
	editor.move_home()
	assert editor.col == 0
	editor.move_left()
	assert editor.row == 0 && editor.col == 4
	editor.move_right()
	assert editor.row == 1 && editor.col == 0
}

fn test_cut_and_paste_restores_line_oriented_buffers() {
	mut editor := editor_from_document(decode_document('one\r\ntwo\nthree'.bytes(), 'cut.txt')!)
	editor.move_to(1, 0)
	editor.cut_line()
	assert editor.document.text() == 'one\r\nthree'
	editor.paste()
	assert editor.document.text() == 'one\r\ntwo\nthree'

	editor.move_to(2, 0)
	editor.cut_line()
	assert editor.document.text() == 'one\r\ntwo\n'
	editor.paste()
	assert editor.document.text() == 'one\r\ntwo\nthree'

	editor = editor_from_document(decode_document('solo'.bytes(), 'cut.txt')!)
	editor.cut_line()
	assert editor.document.text() == ''
	editor.paste()
	assert editor.document.text() == 'solo'

	editor = editor_from_document(decode_document('a\n'.bytes(), 'cut.txt')!)
	editor.move_to(1, 0)
	editor.cut_line()
	assert editor.document.text() == 'a\n'
	editor.paste()
	assert editor.document.text() == 'a\n'
}

fn test_search_navigation_counts_and_replace() {
	mut editor := editor_from_document(decode_document('Alpha alpha\nálpha alpha\nALPHA'.bytes(),
		'search.md')!)
	assert editor.find_matches('alpha', true).len == 2
	assert editor.find_matches('alpha', false).len == 4
	assert editor.find_matches('álpha', true).len == 1
	assert editor.find_matches('', true).len == 0

	first := editor.find_next('alpha', true)!
	assert first.row == 0 && first.col == 6
	assert editor.row == 0 && editor.col == 11
	second := editor.find_next('alpha', true)!
	assert second.row == 1 && second.col == 6
	wrapped := editor.find_next('alpha', true)!
	assert wrapped.row == 0 && wrapped.col == 6
	editor.move_to(0, 0)
	previous := editor.find_previous('alpha', true)!
	assert previous.row == 1 && previous.col == 6
	assert !editor.modified

	count := editor.replace_all('alpha', 'β', true)!
	assert count == 2
	assert editor.document.text() == 'Alpha β\nálpha β\nALPHA'
	assert editor.modified
}

fn test_replace_all_zero_matches_and_invalid_multiline_replacement() {
	mut editor := editor_from_document(decode_document('plain text'.bytes(), 'replace.txt')!)
	assert editor.replace_all('missing', 'x', true)! == 0
	assert !editor.modified
	editor.replace_all('plain', 'two\nlines', true) or {
		assert err.msg().contains('one line')
		return
	}
	assert false, 'multiline replacement was accepted'
}

fn test_modified_state_and_save_clear_it() {
	dir := make_test_directory('modified-state')!
	path := os.join_path(dir, 'state.txt')
	mut editor := editor_from_document(new_document(path))
	assert !editor.modified
	editor.move_right()
	editor.move_home()
	assert !editor.modified
	editor.insert_text('hé😀')
	assert editor.modified
	editor.save_current()!
	assert !editor.modified
	assert os.read_bytes(path)! == 'hé😀'.bytes()
	editor.cut_line()
	assert editor.modified
	editor.save_current()!
	assert !editor.modified
	assert os.read_bytes(path)!.len == 0
	editor.insert_rune(`x`)
	assert editor.modified
	editor.save_to(os.join_path(dir, 'state.bin')) or {
		assert err.msg().contains('unsupported extension')
	}
	assert editor.modified
}
