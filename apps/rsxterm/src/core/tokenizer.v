module core

import encoding.utf8
import strings

// tokenize parses quotes and a small backslash escape set without shell expansion.
pub fn tokenize(line string) ![]string {
	if line.len > max_line_bytes {
		return error('input exceeds ${max_line_bytes} bytes')
	}
	if !utf8.validate_str(line) {
		return error('input is not valid UTF-8')
	}
	mut tokens := []string{}
	mut token := strings.new_builder(64)
	mut quote := u8(0)
	mut escaped := false
	mut started := false
	for index := 0; index < line.len; index++ {
		character := line[index]
		if (character < 0x20 && character != `\t`) || character == 0x7f {
			return error('input contains a control character')
		}
		if escaped {
			token.write_u8(character)
			escaped = false
			started = true
			if token.len > max_token_bytes {
				return error('token exceeds ${max_token_bytes} bytes')
			}
			continue
		}
		if character == `\\` && quote != `'` && index + 1 < line.len {
			next := line[index + 1]
			if next == ` ` || next == `\t` || next == `'` || next == `"` || next == `\\` {
				escaped = true
				started = true
				continue
			}
		}
		if quote != 0 {
			if character == quote {
				quote = 0
			} else {
				token.write_u8(character)
			}
			started = true
			if token.len > max_token_bytes {
				return error('token exceeds ${max_token_bytes} bytes')
			}
			continue
		}
		if character == `'` || character == `"` {
			quote = character
			started = true
			continue
		}
		if character == ` ` || character == `\t` {
			if started {
				if tokens.len >= max_tokens {
					return error('input exceeds ${max_tokens} tokens')
				}
				tokens << token.str()
				token = strings.new_builder(64)
				started = false
			}
			continue
		}
		token.write_u8(character)
		started = true
		if token.len > max_token_bytes {
			return error('token exceeds ${max_token_bytes} bytes')
		}
	}
	if quote != 0 {
		return error('unterminated ${if quote == `'` { 'single' } else { 'double' }} quote')
	}
	if escaped {
		token.write_u8(`\\`)
	}
	if started {
		if tokens.len >= max_tokens {
			return error('input exceeds ${max_tokens} tokens')
		}
		tokens << token.str()
	}
	return tokens
}
