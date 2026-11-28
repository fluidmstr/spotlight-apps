module core

import os
import strings

// split_command tokenizes the small Findit command language. Single and double
// quotes preserve spaces; a backslash escapes the next character outside
// single quotes.
pub fn split_command(line string) []string {
	mut tokens := []string{}
	mut token := strings.new_builder(64)
	mut quote := u8(0)
	mut escaped := false
	mut started := false
	for i := 0; i < line.len; i++ {
		ch := line[i]
		if escaped {
			token.write_u8(ch)
			escaped = false
			started = true
			continue
		}
		if ch == `\\` && quote != `'` {
			if i + 1 < line.len {
				next := line[i + 1]
				if next == ` ` || next == `\t` || next == `'` || next == `"` || next == `\\` {
					escaped = true
					started = true
					continue
				}
			}
			token.write_u8(ch)
			started = true
			continue
		}
		if quote != 0 {
			if ch == quote {
				quote = 0
			} else {
				token.write_u8(ch)
			}
			started = true
			continue
		}
		if ch == `'` || ch == `"` {
			quote = ch
			started = true
			continue
		}
		if ch == ` ` || ch == `\t` {
			if started {
				tokens << token.str()
				token = strings.new_builder(64)
				started = false
			}
			continue
		}
		token.write_u8(ch)
		started = true
	}
	if escaped {
		token.write_u8(`\\`)
	}
	if started {
		tokens << token.str()
	}
	return tokens
}

// resolve_path maps a user path against the Findit current directory.
pub fn resolve_path(cwd string, input string) string {
	if input == '' {
		return cwd
	}
	expanded := os.expand_tilde_to_home(input)
	if os.is_abs_path(expanded) {
		return os.norm_path(expanded)
	}
	return os.norm_path(os.join_path(cwd, expanded))
}

// is_remove_root refuses operations that would target an empty path, a
// filesystem root or the user's home directory.
pub fn is_remove_root(path string) bool {
	if path == '' {
		return true
	}
	norm := os.norm_path(path)
	home := os.norm_path(os.home_dir())
	return norm == filesystem_root(norm) || norm == home
}

fn filesystem_root(path string) string {
	mut current := path
	for i := 0; i < 64; i++ {
		parent := os.dir(current)
		if parent == '' || parent == current {
			return current
		}
		current = parent
	}
	return current
}
