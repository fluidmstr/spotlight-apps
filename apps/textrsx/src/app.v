module main

enum Mode {
	edit
	save_path
	search
	replace_query
	replacement
	exit_confirm
}

struct App {
mut:
	editor          Editor
	mode            Mode = .edit
	prompt          []rune
	pending_query   string
	exit_after_save bool
	status          string
	quit            bool
	top             int
	left            int
}

fn new_app(document Document) App {
	return App{
		editor: editor_from_document(document)
		status: 'Ready'
	}
}

fn (mut a App) handle_key(key Key) {
	match a.mode {
		.edit { a.handle_editor_key(key) }
		.save_path, .search, .replace_query, .replacement { a.handle_prompt_key(key) }
		.exit_confirm { a.handle_confirm_key(key) }
	}
}

fn (mut a App) handle_editor_key(key Key) {
	match key.kind {
		.character {
			a.editor.insert_rune(key.r)
		}
		.tab {
			a.editor.insert_rune(`\t`)
		}
		.enter {
			a.editor.insert_line_break(a.editor.document.default_newline)
		}
		.backspace {
			a.editor.backspace()
		}
		.delete {
			a.editor.delete()
		}
		.left {
			a.editor.move_left()
		}
		.right {
			a.editor.move_right()
		}
		.up {
			a.editor.move_up()
		}
		.down {
			a.editor.move_down()
		}
		.home {
			a.editor.move_home()
		}
		.end {
			a.editor.move_end()
		}
		.cut {
			a.editor.cut_line()
			a.status = 'Line cut'
		}
		.paste {
			a.editor.paste()
			a.status = 'Line pasted'
		}
		.save {
			a.begin_save()
		}
		.exit {
			a.request_exit()
		}
		.search {
			a.begin_prompt(.search, '')
		}
		.replace {
			a.begin_prompt(.replace_query, '')
		}
		.escape {}
		.eof {
			a.request_exit()
		}
		.unknown {}
	}
}

fn (mut a App) handle_prompt_key(key Key) {
	match key.kind {
		.character {
			a.prompt << key.r
		}
		.tab {
			a.prompt << `\t`
		}
		.backspace {
			if a.prompt.len > 0 {
				a.prompt.delete_last()
			}
		}
		.enter {
			a.commit_prompt()
		}
		.escape {
			a.cancel_prompt()
		}
		.unknown {}
		else {}
	}
}

fn (mut a App) handle_confirm_key(key Key) {
	if key.kind != .character {
		if key.kind == .escape || key.kind == .exit {
			a.mode = .edit
			a.status = 'Exit cancelled'
		}
		return
	}
	match key.r {
		`y`, `Y` {
			a.confirm_exit(true)
		}
		`n`, `N` {
			a.confirm_exit(false)
		}
		`c`, `C` {
			a.mode = .edit
			a.status = 'Exit cancelled'
		}
		else {}
	}
}

fn (mut a App) begin_prompt(mode Mode, initial string) {
	a.mode = mode
	a.prompt = initial.runes()
	a.left = 0
}

fn (mut a App) cancel_prompt() {
	a.mode = .edit
	a.exit_after_save = false
	a.status = 'Cancelled'
}

fn (mut a App) begin_save() {
	if a.editor.document.path.len > 0 {
		a.editor.save_current() or {
			a.status = 'Save failed: ${err.msg()}'
			return
		}
		a.status = 'Saved ${a.editor.document.encode_bytes().len} bytes'
		return
	}
	a.exit_after_save = false
	a.begin_prompt(.save_path, '')
}

fn (mut a App) request_exit() {
	if !a.editor.modified {
		a.quit = true
		return
	}
	a.mode = .exit_confirm
	a.status = 'Save modified buffer?'
}

fn (mut a App) confirm_exit(save bool) {
	if !save {
		a.mode = .edit
		a.quit = true
		a.status = 'Changes discarded'
		return
	}
	if a.editor.document.path.len == 0 {
		a.exit_after_save = true
		a.begin_prompt(.save_path, '')
		return
	}
	a.editor.save_current() or {
		a.mode = .edit
		a.status = 'Save failed: ${err.msg()}'
		return
	}
	a.mode = .edit
	a.quit = true
}

fn (mut a App) commit_prompt() {
	value := a.prompt.string()
	mode := a.mode
	a.mode = .edit
	match mode {
		.save_path {
			a.editor.save_to(value) or {
				a.mode = .save_path
				a.status = 'Save failed: ${err.msg()}'
				return
			}
			a.status = 'Saved ${a.editor.document.encode_bytes().len} bytes'
			if a.exit_after_save {
				a.quit = true
			}
			a.exit_after_save = false
		}
		.search {
			if value.len == 0 {
				a.status = 'Search text must not be empty'
				return
			}
			a.editor.find_next(value, true) or {
				a.status = 'Not found: ${value}'
				return
			}
			a.status = 'Found at line ${a.editor.row + 1}; ${a.editor.find_matches(value, true).len} match(es)'
		}
		.replace_query {
			if value.len == 0 {
				a.status = 'Search text must not be empty'
				return
			}
			a.pending_query = value
			a.begin_prompt(.replacement, '')
		}
		.replacement {
			count := a.editor.replace_all(a.pending_query, value, true) or {
				a.status = 'Replace failed: ${err.msg()}'
				return
			}
			a.status = 'Replaced ${count} match(es)'
		}
		.edit, .exit_confirm {}
	}
}

// handle_line drives the same editor operations when raw key input is unavailable.
fn (mut a App) handle_line(input string) {
	if a.mode != .edit {
		if a.mode == .exit_confirm {
			command := parse_line_command(input)
			match command.name {
				'yes', 'y' {
					a.confirm_exit(true)
				}
				'no', 'n' {
					a.confirm_exit(false)
				}
				'cancel', 'c' {
					a.mode = .edit
					a.status = 'Exit cancelled'
				}
				else {
					a.status = 'Enter yes, no, or cancel'
				}
			}
		} else {
			a.prompt = input.runes()
			a.commit_prompt()
		}
		return
	}
	command := parse_line_command(input)
	match command.name {
		'insert', 'text' {
			a.editor.insert_text(command.argument)
		}
		'set' {
			text := command.argument.runes()
			if text != a.editor.document.lines[a.editor.row].text {
				a.editor.document.lines[a.editor.row].text = text
				a.editor.col = text.len
				a.editor.vertical_col = -1
				a.editor.modified = true
			}
		}
		'left' {
			a.editor.move_left()
		}
		'right' {
			a.editor.move_right()
		}
		'up' {
			a.editor.move_up()
		}
		'down' {
			a.editor.move_down()
		}
		'home' {
			a.editor.move_home()
		}
		'end' {
			a.editor.move_end()
		}
		'position' {
			parts := command.argument.split(' ')
			if parts.len != 2 {
				a.status = 'Usage: :position LINE COLUMN (zero based)'
				return
			}
			a.editor.move_to(parts[0].int(), parts[1].int())
		}
		'backspace' {
			a.editor.backspace()
		}
		'delete' {
			a.editor.delete()
		}
		'newline' {
			a.editor.insert_line_break(a.editor.document.default_newline)
		}
		'tab' {
			a.editor.insert_rune(`\t`)
		}
		'cut' {
			a.editor.cut_line()
			a.status = 'Line cut'
		}
		'paste' {
			a.editor.paste()
			a.status = 'Line pasted'
		}
		'save' {
			if command.argument.len > 0 {
				a.editor.save_to(command.argument) or {
					a.status = 'Save failed: ${err.msg()}'
					return
				}
				a.status = 'Saved ${a.editor.document.encode_bytes().len} bytes'
			} else {
				a.begin_save()
			}
		}
		'saveas' {
			if command.argument.len == 0 {
				a.begin_prompt(.save_path, '')
			} else {
				a.editor.save_to(command.argument) or {
					a.status = 'Save failed: ${err.msg()}'
					return
				}
				a.status = 'Saved ${a.editor.document.encode_bytes().len} bytes'
			}
		}
		'search' {
			if command.argument.len == 0 {
				a.status = 'Usage: :search TEXT'
				return
			}
			a.editor.find_next(command.argument, true) or {
				a.status = 'Not found: ${command.argument}'
				return
			}
			a.status = 'Found at line ${a.editor.row + 1}; ${a.editor.find_matches(command.argument, true).len} match(es)'
		}
		'previous' {
			if command.argument.len == 0 {
				a.status = 'Usage: :previous TEXT'
				return
			}
			a.editor.find_previous(command.argument, true) or {
				a.status = 'Not found: ${command.argument}'
				return
			}
			a.status = 'Found at line ${a.editor.row + 1}; ${a.editor.find_matches(command.argument, true).len} match(es)'
		}
		'replace' {
			query, replacement := command.argument.split_once('|') or {
				a.status = 'Usage: :replace SEARCH|REPLACEMENT'
				return
			}
			count := a.editor.replace_all(query, replacement, true) or {
				a.status = 'Replace failed: ${err.msg()}'
				return
			}
			a.status = 'Replaced ${count} match(es)'
		}
		'quit', 'exit' {
			a.request_exit()
		}
		'status' {
			a.status = a.document_status()
		}
		'help' {
			a.status = 'Plain text inserts; :help commands; :quit exits'
		}
		else {
			a.status = 'Unknown command: :${command.name}'
		}
	}
}

fn (a &App) prompt_label() string {
	return match a.mode {
		.save_path { 'Save As path: ' }
		.search { 'Search: ' }
		.replace_query { 'Replace search: ' }
		.replacement { 'Replace with: ' }
		else { '' }
	}
}

fn (a &App) document_status() string {
	modified := if a.editor.modified { 'Modified' } else { 'Unmodified' }
	return '${encoding_label(a.editor.document.encoding)} ${a.editor.document.newline_label()} ${modified}'
}
