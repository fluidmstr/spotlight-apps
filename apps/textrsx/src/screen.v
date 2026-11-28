module main

const editor_help = '^O Save  ^X Exit  ^K Cut  ^U Paste  ^W Search  Ctrl+Backslash Replace'

fn encoding_label(encoding Encoding) string {
	return match encoding {
		.utf8 { 'UTF-8' }
		.utf16le { 'UTF-16LE' }
	}
}

fn display_cells(text string) []rune {
	mut cells := []rune{}
	mut column := 0
	for r in text.runes() {
		if r == `\t` {
			count := 4 - (column % 4)
			for _ in 0 .. count {
				cells << ` `
			}
			column += count
		} else {
			if r < ` ` || r == `\x7f` {
				cells << `?`
			} else {
				cells << r
			}
			column++
		}
	}
	return cells
}

fn display_column(text string, rune_column int) int {
	mut column := 0
	for i, r in text.runes() {
		if i >= rune_column {
			break
		}
		if r == `\t` {
			column += 4 - (column % 4)
		} else {
			column++
		}
	}
	return column
}

fn fit_text(text string, width int) string {
	if width <= 0 {
		return ''
	}
	cells := display_cells(text)
	if cells.len > width {
		mut result := cells[..int_max(0, width - 1)].string()
		result += '~'
		return result
	}
	return cells.string() + ' '.repeat(width - cells.len)
}

fn (mut a App) adjust_viewport(width int, height int) {
	content_width := int_max(1, width - 1)
	content_height := int_max(1, height - 3)
	line := a.editor.document.lines[a.editor.row].text.string()
	cursor_column := display_column(line, a.editor.col)
	if a.editor.row < a.top {
		a.top = a.editor.row
	}
	if a.editor.row >= a.top + content_height {
		a.top = a.editor.row - content_height + 1
	}
	if cursor_column < a.left {
		a.left = cursor_column
	}
	if cursor_column >= a.left + content_width {
		a.left = cursor_column - content_width + 1
	}
}

fn (a &App) header_text() string {
	path := if a.editor.document.path.len > 0 { a.editor.document.path } else { '[No Name]' }
	mark := if a.editor.modified { ' *' } else { '' }
	bom := if a.editor.document.bom { ' BOM' } else { '' }
	return 'Textrsx${mark} - ${path}  [${encoding_label(a.editor.document.encoding)}${bom}/${a.editor.document.newline_label()}]'
}

fn (a &App) status_text() string {
	if a.mode in [.save_path, .search, .replace_query, .replacement] {
		return a.prompt_label() + a.prompt.string()
	}
	if a.mode == .exit_confirm {
		return 'Save modified buffer? [y]es / [n]o / [c]ancel'
	}
	final_newline := if a.editor.document.lines.len > 1
		&& a.editor.document.lines.last().ending == .none {
		' / no final newline'
	} else {
		''
	}
	return '${a.status} | Ln ${a.editor.row + 1}, Col ${a.editor.col + 1} | ${encoding_label(a.editor.document.encoding)} ${a.editor.document.newline_label()}${final_newline}'
}

fn (mut a App) render(width int, height int) {
	if width <= 0 || height <= 0 {
		return
	}
	usable_width := int_max(1, width - 1)
	content_height := int_max(0, height - 3)
	a.adjust_viewport(width, height)
	for screen_row in 0 .. height {
		mut text := ''
		if screen_row == 0 {
			text = a.header_text()
		} else if screen_row < 1 + content_height {
			line_index := a.top + screen_row - 1
			if line_index < a.editor.document.lines.len {
				cells := display_cells(a.editor.document.lines[line_index].text.string())
				start := int_min(a.left, cells.len)
				end := int_min(start + usable_width, cells.len)
				text = cells[start..end].string()
			}
		} else if screen_row == height - 2 {
			text = a.status_text()
		} else if screen_row == height - 1 {
			text = editor_help
		}
		print('\x1b[${screen_row + 1};1H\x1b[2K${fit_text(text, usable_width)}')
	}
	line := a.editor.document.lines[a.editor.row].text.string()
	mut cursor_column := display_column(line, a.editor.col)
	mut cursor_row := a.editor.row - a.top + 2
	if a.mode in [.save_path, .search, .replace_query, .replacement] {
		cursor_column = display_column(a.prompt_label() + a.prompt.string(), (a.prompt_label() +
			a.prompt.string()).runes().len)
		cursor_row = height - 1
	} else if a.mode == .exit_confirm {
		cursor_column = 0
		cursor_row = height - 1
	}
	cursor_column = int_max(0, int_min(cursor_column - a.left, usable_width - 1))
	cursor_row = int_max(1, int_min(cursor_row, height))
	print('\x1b[${cursor_row};${cursor_column + 1}H\x1b[?25h')
	flush_stdout()
}

fn enter_screen() {
	print('\x1b[?1049h\x1b[?25l')
	flush_stdout()
}

fn leave_screen() {
	print('\x1b[0m\x1b[?25h\x1b[?1049l')
	flush_stdout()
}

fn (a &App) render_line_mode() {
	line := if a.editor.document.lines.len > 0 {
		a.editor.document.lines[a.editor.row].text.string()
	} else {
		''
	}
	println(a.header_text())
	println(a.status_text())
	println('Line ${a.editor.row + 1}/${a.editor.document.lines.len}: ${line}')
}
