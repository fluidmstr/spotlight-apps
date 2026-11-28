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

fn test_exit_confirmation_discards_or_saves_modified_buffer() {
	dir := make_test_directory('exit-confirmation')!
	path := os.join_path(dir, 'exit.txt')
	mut discard := new_app(new_document(path))
	discard.handle_line(':set changed')
	discard.handle_line(':quit')
	assert discard.mode == .exit_confirm
	assert !discard.quit
	discard.handle_line(':no')
	assert discard.quit
	assert !os.exists(path)

	mut save := new_app(new_document(path))
	save.handle_line(':set saved')
	save.handle_line(':quit')
	save.handle_line(':yes')
	assert save.quit
	assert os.read_bytes(path)! == 'saved'.bytes()

	mut save_as := new_app(new_document(''))
	save_as.handle_line(':set named')
	save_as.handle_line(':quit')
	save_as.handle_line(':yes')
	assert save_as.mode == .save_path
	assert !save_as.quit
	named_path := os.join_path(dir, 'named.md')
	save_as.handle_line(named_path)
	assert save_as.quit
	assert os.read_bytes(named_path)! == 'named'.bytes()
}

fn test_save_prompt_rejects_unsupported_extension() {
	dir := make_test_directory('save-prompt-extension')!
	path := os.join_path(dir, 'unsupported.bin')
	mut app := new_app(new_document(''))
	app.handle_key(Key{ kind: .character, r: `x` })
	app.handle_key(Key{ kind: .save })
	assert app.mode == .save_path
	for r in path.runes() {
		app.handle_key(Key{ kind: .character, r: r })
	}
	app.handle_key(Key{ kind: .enter })
	assert app.mode == .save_path
	assert app.status.contains('unsupported extension')
	assert app.editor.modified
	assert !os.exists(path)
}

fn test_line_fallback_uses_core_edit_search_replace_and_save() {
	dir := make_test_directory('line-fallback')!
	path := os.join_path(dir, 'fallback.md')
	mut app := new_app(new_document(path))
	app.handle_line(':set hé😀')
	app.handle_line(':newline')
	app.handle_line(':insert 界')
	assert app.editor.document.text() == 'hé😀\n界'
	app.handle_line(':search 😀')
	assert app.status.contains('Found')
	app.handle_line(':replace hé|hello')
	assert app.editor.document.text() == 'hello😀\n界'
	app.handle_line(':previous 😀')
	assert app.editor.row == 0
	app.handle_line(':save')
	assert !app.editor.modified
	assert os.read_bytes(path)! == 'hello😀\n界'.bytes()
	app.handle_line(':quit')
	assert app.quit
}

fn test_line_fallback_discard_keeps_original_file() {
	dir := make_test_directory('line-discard')!
	path := os.join_path(dir, 'original.txt')
	os.write_file_array(path, 'original\r\n'.bytes())!
	mut app := new_app(load_document(path)!)
	app.handle_line(':set changed')
	app.handle_line(':quit')
	app.handle_line(':cancel')
	assert app.mode == .edit && !app.quit
	app.handle_line(':quit')
	app.handle_line(':no')
	assert app.quit
	assert os.read_bytes(path)! == 'original\r\n'.bytes()
}
