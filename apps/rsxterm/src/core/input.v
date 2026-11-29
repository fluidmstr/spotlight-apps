module core

import os

// InputLine distinguishes end of input from an empty command line.
pub struct InputLine {
pub:
	eof  bool
	line string
}

// read_bounded_line reads at most max_line_bytes before requiring a line ending.
pub fn read_bounded_line(mut input os.File) !InputLine {
	mut line := []u8{cap: max_line_bytes}
	mut byte := []u8{len: 1}
	for {
		count := input.read(mut byte) or {
			if err is os.Eof {
				return InputLine{
					eof:  line.len == 0
					line: line.bytestr()
				}
			}
			return error('cannot read standard input: ${err.msg()}')
		}
		if count == 0 {
			return InputLine{
				eof:  line.len == 0
				line: line.bytestr()
			}
		}
		if byte[0] == `\n` {
			return InputLine{
				line: line.bytestr().trim_right('\r')
			}
		}
		if line.len >= max_line_bytes {
			return error('input exceeds ${max_line_bytes} bytes')
		}
		line << byte[0]
	}
	return error('input reader ended unexpectedly')
}
