module main

import os
import term

const version = $embed_file('@DIR/../VERSION').to_string().trim_space()
const collection_version = $embed_file('@DIR/../../../VERSION').to_string().trim_space()

const usage = 'Usage: textrsx [--line] [--version] [file.txt|file.md]

Keys: ^O Save  ^X Exit  ^K Cut line  ^U Paste  ^W Search  Ctrl+\\ Replace
      Arrow keys, Home/End, Backspace, Delete, Enter, and Tab edit text.

--line forces the line-oriented fallback for redirected or non-raw input.
Fallback: plain text inserts; :set TEXT replaces the current line; :newline,
:backspace, :delete, :cut, :paste, :search TEXT, :previous TEXT,
:replace SEARCH|REPLACEMENT, :save [PATH], :saveas PATH, and :quit.
Exit confirmation accepts :yes, :no, or :cancel.'

fn main() {
	exit(run(os.args))
}

fn run(args []string) int {
	mut force_line := false
	mut path := ''
	mut options := true
	for arg in args[1..] {
		if options && arg == '--' {
			options = false
			continue
		}
		if options && arg in ['--help', '-h'] {
			println(usage)
			return 0
		}
		if options && arg == '--version' {
			println('Textrsx ${version} (collection ${collection_version})')
			return 0
		}
		if options && arg == '--line' {
			force_line = true
			continue
		}
		if options && arg.starts_with('-') {
			eprintln('textrsx: unknown option ${arg}')
			return 1
		}
		if path.len > 0 {
			eprintln('textrsx: expected at most one file path')
			return 1
		}
		path = arg
	}
	document := if path.len > 0 {
		load_document_or_new(path) or {
			eprintln('textrsx: ${err.msg()}')
			return 1
		}
	} else {
		new_document('')
	}
	mut app := new_app(document)
	if force_line || os.is_atty(0) <= 0 || os.getenv('TERM') == 'dumb' {
		return run_line_mode(mut app)
	}
	mut raw_input := RawInput{}
	if !raw_input.open() {
		return run_line_mode(mut app)
	}
	enable_ansi_output()
	enter_screen()
	defer {
		raw_input.close()
	}
	defer {
		leave_screen()
	}
	for !app.quit {
		width, height := term.get_terminal_size()
		app.render(width, height)
		key := raw_input.read_key() or {
			if app.editor.modified {
				eprintln('textrsx: input closed with unsaved changes')
				return 1
			}
			app.quit = true
			continue
		}
		app.handle_key(key)
	}
	return 0
}

fn load_document_or_new(path string) !Document {
	validate_path(path)!
	if os.exists(path) {
		return load_document(path)
	}
	return new_document(path)
}

fn run_line_mode(mut app App) int {
	for !app.quit {
		app.render_line_mode()
		line := os.input_opt('textrsx> ') or {
			if app.editor.modified {
				eprintln('textrsx: input closed with unsaved changes')
				return 1
			}
			return 0
		}
		app.handle_line(line)
	}
	return 0
}
