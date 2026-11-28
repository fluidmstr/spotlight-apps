module main

import os

struct Match {
	row int
	col int
	len int
}

struct Clipboard {
mut:
	lines           []Line
	offset          int
	replace_current bool
}

struct Editor {
mut:
	document     Document
	row          int
	col          int
	vertical_col int = -1
	modified     bool
	clipboard    Clipboard
}

// editor_from_document wraps a decoded document with an editing cursor.
fn editor_from_document(document Document) Editor {
	return Editor{
		document: document
	}
}

// insert_rune inserts one printable Unicode rune or a tab.
fn (mut e Editor) insert_rune(r rune) {
	if r in [`\r`, `\n`, `\x7f`] || (r < ` ` && r != `\t`) {
		return
	}
	e.document.lines[e.row].text.insert(e.col, r)
	e.col++
	e.vertical_col = -1
	e.modified = true
}

// insert_text inserts Unicode text and honors explicit LF, CRLF, or CR breaks.
fn (mut e Editor) insert_text(text string) {
	runes := text.runes()
	for i := 0; i < runes.len; i++ {
		r := runes[i]
		match r {
			`\r` {
				if i + 1 < runes.len && runes[i + 1] == `\n` {
					i++
					e.insert_line_break(.crlf)
				} else {
					e.insert_line_break(.cr)
				}
			}
			`\n` {
				e.insert_line_break(.lf)
			}
			else {
				e.insert_rune(r)
			}
		}
	}
}

// insert_line_break splits the current line without changing its final-newline state.
fn (mut e Editor) insert_line_break(ending Newline) {
	if ending == .none {
		return
	}
	line := e.document.lines[e.row]
	suffix := line.text[e.col..].clone()
	e.document.lines[e.row].text = line.text[..e.col].clone()
	e.document.lines[e.row].ending = ending
	e.document.lines.insert(e.row + 1, Line{
		text:   suffix
		ending: line.ending
	})
	e.row++
	e.col = 0
	e.vertical_col = -1
	e.modified = true
}

// backspace deletes the rune before the cursor or joins the previous line.
fn (mut e Editor) backspace() {
	if e.col > 0 {
		e.document.lines[e.row].text.delete(e.col - 1)
		e.col--
		e.vertical_col = -1
		e.modified = true
		return
	}
	if e.row == 0 {
		return
	}
	previous := e.document.lines[e.row - 1]
	current := e.document.lines[e.row]
	e.document.lines[e.row - 1].text << current.text
	e.document.lines[e.row - 1].ending = current.ending
	e.document.lines.delete(e.row)
	e.row--
	e.col = previous.text.len
	e.vertical_col = -1
	e.modified = true
}

// delete removes the rune after the cursor or joins the following line.
fn (mut e Editor) delete() {
	line := e.document.lines[e.row]
	if e.col < line.text.len {
		e.document.lines[e.row].text.delete(e.col)
		e.vertical_col = -1
		e.modified = true
		return
	}
	if e.row + 1 >= e.document.lines.len {
		return
	}
	next := e.document.lines[e.row + 1]
	e.document.lines[e.row].text << next.text
	e.document.lines[e.row].ending = next.ending
	e.document.lines.delete(e.row + 1)
	e.vertical_col = -1
	e.modified = true
}

// move_left moves one Unicode rune, crossing a line boundary when possible.
fn (mut e Editor) move_left() {
	if e.col > 0 {
		e.col--
	} else if e.row > 0 {
		e.row--
		e.col = e.document.lines[e.row].text.len
	}
	e.vertical_col = -1
}

// move_right moves one Unicode rune, crossing a line boundary when possible.
fn (mut e Editor) move_right() {
	if e.col < e.document.lines[e.row].text.len {
		e.col++
	} else if e.row + 1 < e.document.lines.len {
		e.row++
		e.col = 0
	}
	e.vertical_col = -1
}

// move_up preserves the preferred visual column across short lines.
fn (mut e Editor) move_up() {
	if e.row == 0 {
		return
	}
	if e.vertical_col < 0 {
		e.vertical_col = e.col
	}
	e.row--
	e.col = int_min(e.vertical_col, e.document.lines[e.row].text.len)
}

// move_down preserves the preferred visual column across short lines.
fn (mut e Editor) move_down() {
	if e.row + 1 >= e.document.lines.len {
		return
	}
	if e.vertical_col < 0 {
		e.vertical_col = e.col
	}
	e.row++
	e.col = int_min(e.vertical_col, e.document.lines[e.row].text.len)
}

// move_home moves to the beginning of the current line.
fn (mut e Editor) move_home() {
	e.col = 0
	e.vertical_col = -1
}

// move_end moves to the end of the current line.
fn (mut e Editor) move_end() {
	e.col = e.document.lines[e.row].text.len
	e.vertical_col = -1
}

// move_to clamps a requested line and rune column to the buffer.
fn (mut e Editor) move_to(row int, col int) {
	e.row = int_max(0, int_min(row, e.document.lines.len - 1))
	e.col = int_max(0, int_min(col, e.document.lines[e.row].text.len))
	e.vertical_col = -1
}

// cut_line places the complete current line in the line-oriented cut buffer.
fn (mut e Editor) cut_line() {
	line := e.document.lines[e.row]
	e.clipboard = Clipboard{
		lines: [Line{
			text:   line.text.clone()
			ending: line.ending
		}]
	}
	if e.document.lines.len == 1 {
		e.document.lines[0] = Line{}
		e.col = 0
		e.clipboard.replace_current = true
	} else if e.row + 1 < e.document.lines.len {
		e.document.lines.delete(e.row)
		e.col = 0
	} else {
		e.document.lines.delete(e.row)
		e.row--
		e.col = e.document.lines[e.row].text.len
		e.clipboard.offset = 1
	}
	e.vertical_col = -1
	e.modified = true
}

// paste inserts the cut line at the cursor's line boundary.
fn (mut e Editor) paste() {
	if e.clipboard.lines.len == 0 {
		return
	}
	if e.clipboard.replace_current && e.document.lines.len == 1 {
		line := e.clipboard.lines[0]
		e.document.lines[0] = Line{
			text:   line.text.clone()
			ending: line.ending
		}
		e.row = 0
		e.col = 0
	} else {
		mut insert_at := int_min(e.row + e.clipboard.offset, e.document.lines.len)
		for line in e.clipboard.lines {
			e.document.lines.insert(insert_at, Line{
				text:   line.text.clone()
				ending: line.ending
			})
			insert_at++
		}
		e.row = int_min(e.row + e.clipboard.offset, e.document.lines.len - 1)
		e.col = 0
	}
	e.vertical_col = -1
	e.modified = true
}

fn rune_slice_equal(a []rune, b []rune, case_sensitive bool) bool {
	if a.len != b.len {
		return false
	}
	for i, r in a {
		left := r.str()
		right := b[i].str()
		if !case_sensitive {
			if left.to_lower() != right.to_lower() {
				return false
			}
		} else if left != right {
			return false
		}
	}
	return true
}

fn line_match_at(line []rune, query []rune, start int, case_sensitive bool) bool {
	if start + query.len > line.len {
		return false
	}
	return rune_slice_equal(line[start..start + query.len], query, case_sensitive)
}

// find_matches returns case-configurable, line-oriented Unicode matches.
fn (e &Editor) find_matches(query string, case_sensitive bool) []Match {
	if query.len == 0 {
		return []Match{}
	}
	needle := query.runes()
	mut matches := []Match{}
	for row, line in e.document.lines {
		for col := 0; col + needle.len <= line.text.len; col++ {
			if line_match_at(line.text, needle, col, case_sensitive) {
				matches << Match{
					row: row
					col: col
					len: needle.len
				}
			}
		}
	}
	return matches
}

// find_next searches forward from the cursor and wraps at the document end.
fn (mut e Editor) find_next(query string, case_sensitive bool) !Match {
	matches := e.find_matches(query, case_sensitive)
	if matches.len == 0 {
		return error('search text not found')
	}
	for found in matches {
		if found.row > e.row || (found.row == e.row && found.col >= e.col) {
			e.select_match(found)
			return found
		}
	}
	e.select_match(matches[0])
	return matches[0]
}

// find_previous searches backward from the cursor and wraps at the start.
fn (mut e Editor) find_previous(query string, case_sensitive bool) !Match {
	matches := e.find_matches(query, case_sensitive)
	if matches.len == 0 {
		return error('search text not found')
	}
	for i := matches.len - 1; i >= 0; i-- {
		found := matches[i]
		if found.row < e.row || (found.row == e.row && found.col < e.col) {
			e.select_match(found)
			return found
		}
	}
	found := matches.last()
	e.select_match(found)
	return found
}

fn (mut e Editor) select_match(found Match) {
	e.row = found.row
	e.col = found.col + found.len
	e.vertical_col = -1
}

// replace_all replaces line-oriented matches and returns the replacement count.
fn (mut e Editor) replace_all(query string, replacement string, case_sensitive bool) !int {
	if query.len == 0 {
		return error('search text must not be empty')
	}
	if query.contains('\n') || query.contains('\r') || replacement.contains('\n')
		|| replacement.contains('\r') {
		return error('search and replacement must stay on one line')
	}
	needle := query.runes()
	replacement_runes := replacement.runes()
	mut count := 0
	mut first := Match{}
	for row in 0 .. e.document.lines.len {
		line := e.document.lines[row]
		mut output := []rune{}
		mut col := 0
		for col < line.text.len {
			if line_match_at(line.text, needle, col, case_sensitive) {
				if count == 0 {
					first = Match{
						row: row
						col: col
						len: replacement_runes.len
					}
				}
				output << replacement_runes
				col += needle.len
				count++
			} else {
				output << line.text[col]
				col++
			}
		}
		if output != line.text {
			e.document.lines[row].text = output
		}
	}
	if count > 0 {
		e.move_to(first.row, first.col + first.len)
		e.modified = true
	}
	return count
}

// save_to validates the extension before writing and clears modified on success.
fn (mut e Editor) save_to(path string) ! {
	validate_path(path)!
	data := e.document.encode_bytes()
	os.write_file_array(path, data)!
	e.document.path = path
	e.modified = false
}

// save_current writes the document's existing path.
fn (mut e Editor) save_current() ! {
	if e.document.path.len == 0 {
		return error('no file path; use Save As')
	}
	e.save_to(e.document.path)!
}
