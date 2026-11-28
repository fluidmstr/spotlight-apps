module main

import readline

enum KeyKind {
	character
	up
	down
	left
	right
	home
	end
	backspace
	delete
	enter
	tab
	save
	exit
	cut
	paste
	search
	replace
	escape
	eof
	unknown
}

struct Key {
	kind KeyKind
	r    rune
}

struct RawInput {
mut:
	reader readline.Readline
}

// open enables raw console input and reports whether a real terminal is available.
fn (mut i RawInput) open() bool {
	i.reader.enable_raw_mode()
	return i.reader.is_raw && i.reader.is_tty
}

// close restores the console mode saved by open.
fn (mut i RawInput) close() {
	i.reader.disable_raw_mode()
}

// read_key translates console control keys and ANSI escape sequences.
fn (i &RawInput) read_key() !Key {
	code := i.reader.read_char()!
	if code == 27 {
		second := i.reader.read_char() or { return Key{
			kind: .escape
		} }
		if second !in [`[`, `O`] {
			return Key{
				kind: .escape
			}
		}
		mut sequence := [second]
		last := i.reader.read_char() or { return Key{
			kind: .escape
		} }
		sequence << last
		if second == `[` && last >= `0` && last <= `9` {
			terminator := i.reader.read_char() or { return Key{
				kind: .escape
			} }
			sequence << terminator
		}
		return escape_key(sequence)
	}
	return key_from_code(code)
}

fn key_from_code(code int) Key {
	if code > 255 {
		prefix := u32(code) >> 16
		if (prefix == 0 && (code & 0xffff) <= 255) || prefix == 0xe0 {
			base := code & 0xffff
			return match base {
				72 {
					Key{
						kind: .up
					}
				}
				80 {
					Key{
						kind: .down
					}
				}
				75 {
					Key{
						kind: .left
					}
				}
				77 {
					Key{
						kind: .right
					}
				}
				71 {
					Key{
						kind: .home
					}
				}
				79 {
					Key{
						kind: .end
					}
				}
				83 {
					Key{
						kind: .delete
					}
				}
				else {
					Key{
						kind: .unknown
					}
				}
			}
		}
	}
	return match code {
		15 {
			Key{
				kind: .save
			}
		}
		24 {
			Key{
				kind: .exit
			}
		}
		11 {
			Key{
				kind: .cut
			}
		}
		21 {
			Key{
				kind: .paste
			}
		}
		23 {
			Key{
				kind: .search
			}
		}
		28 {
			Key{
				kind: .replace
			}
		}
		3 {
			Key{
				kind: .escape
			}
		}
		8, 127 {
			Key{
				kind: .backspace
			}
		}
		13, 10 {
			Key{
				kind: .enter
			}
		}
		9 {
			Key{
				kind: .tab
			}
		}
		27 {
			Key{
				kind: .escape
			}
		}
		else {
			if code >= 32 {
				Key{
					kind: .character
					r:    rune(code)
				}
			} else {
				Key{
					kind: .unknown
				}
			}
		}
	}
}

fn escape_key(sequence []int) Key {
	if sequence.len < 2 || sequence[0] !in [`[`, `O`] {
		return Key{
			kind: .escape
		}
	}
	last := sequence.last()
	if last == int(`~`) && sequence.len >= 3 {
		return match sequence[1] {
			int(`1`), int(`7`) {
				Key{
					kind: .home
				}
			}
			int(`4`), int(`8`) {
				Key{
					kind: .end
				}
			}
			int(`3`) {
				Key{
					kind: .delete
				}
			}
			int(`5`) {
				Key{
					kind: .up
				}
			}
			int(`6`) {
				Key{
					kind: .down
				}
			}
			else {
				Key{
					kind: .unknown
				}
			}
		}
	}
	return match last {
		int(`A`) {
			Key{
				kind: .up
			}
		}
		int(`B`) {
			Key{
				kind: .down
			}
		}
		int(`C`) {
			Key{
				kind: .right
			}
		}
		int(`D`) {
			Key{
				kind: .left
			}
		}
		int(`H`) {
			Key{
				kind: .home
			}
		}
		int(`F`) {
			Key{
				kind: .end
			}
		}
		else {
			Key{
				kind: .escape
			}
		}
	}
}

struct LineCommand {
	name     string
	argument string
}

// parse_line_command keeps plain text intact for the no-raw-input fallback.
fn parse_line_command(input string) LineCommand {
	if !input.starts_with(':') {
		return LineCommand{
			name:     'insert'
			argument: input
		}
	}
	body := input[1..]
	name, argument := body.split_once(' ') or { body, '' }
	return LineCommand{
		name:     name.to_lower()
		argument: argument
	}
}
