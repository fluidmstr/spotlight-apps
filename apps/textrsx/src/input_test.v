module main

fn test_control_and_extended_key_mapping() {
	assert key_from_code(15).kind == .save
	assert key_from_code(24).kind == .exit
	assert key_from_code(11).kind == .cut
	assert key_from_code(21).kind == .paste
	assert key_from_code(23).kind == .search
	assert key_from_code(28).kind == .replace
	assert key_from_code(8).kind == .backspace
	assert key_from_code(127).kind == .backspace
	assert key_from_code(13).kind == .enter
	assert key_from_code(9).kind == .tab
	character := key_from_code(int(`界`))
	assert character.kind == .character
	assert character.r == `界`
	assert key_from_code((0xe0 << 16) | 72).kind == .up
	assert key_from_code(224 << 16 | 83).kind == .delete
}

fn test_ansi_escape_sequences_map_to_editing_keys() {
	assert escape_key([int(`[`), int(`A`)]).kind == .up
	assert escape_key([int(`[`), int(`B`)]).kind == .down
	assert escape_key([int(`[`), int(`C`)]).kind == .right
	assert escape_key([int(`[`), int(`D`)]).kind == .left
	assert escape_key([int(`[`), int(`H`)]).kind == .home
	assert escape_key([int(`[`), int(`F`)]).kind == .end
	assert escape_key([int(`[`), int(`3`), int(`~`)]).kind == .delete
	assert escape_key([int(`[`), int(`1`), int(`~`)]).kind == .home
	assert escape_key([int(`O`), int(`F`)]).kind == .end
}

fn test_line_command_parser_preserves_plain_unicode_text() {
	command := parse_line_command('  hé😀  ')
	assert command.name == 'insert'
	assert command.argument == '  hé😀  '
	save := parse_line_command(':save some path.txt')
	assert save.name == 'save'
	assert save.argument == 'some path.txt'
	replace := parse_line_command(':replace old|new')
	assert replace.name == 'replace'
	assert replace.argument == 'old|new'
}
