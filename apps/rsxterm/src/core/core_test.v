module core

import encoding.utf8
import json
import os

fn make_console() Console {
	return Console{
		app_version:        '0.1.0'
		collection_version: '26.1.4280.0.1-dev'
	}
}

fn expect_tokenize_error(line string) {
	tokenize(line) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn test_tokenize_quotes_and_escapes() {
	tokens := tokenize('dir "folder one" \'folder two\' plain\\ file ""') or { panic(err) }
	assert tokens == ['dir', 'folder one', 'folder two', 'plain file', '']
	empty := tokenize('   ') or { panic(err) }
	assert empty == []string{}
}

fn test_tokenize_rejects_malformed_and_overlong_input() {
	expect_tokenize_error('dir "unterminated')
	expect_tokenize_error('x'.repeat(max_line_bytes + 1))
	expect_tokenize_error('x'.repeat(max_token_bytes + 1))
	many := ['x'].repeat(max_tokens + 1).join(' ')
	expect_tokenize_error(many)
	expect_tokenize_error('help\x00')
}

fn test_history_is_bounded() {
	mut console := make_console()
	for index := 0; index < max_history_entries + 10; index++ {
		record_history(mut console, 'ver ${index}')
	}
	assert console.history.len == max_history_entries
	assert console.history[0] == 'ver 10'
	assert console.history[max_history_entries - 1] == 'ver 73'
}

fn test_builtin_commands() {
	mut console := make_console()
	assert execute(mut console, 'help', '.').output.contains('launch APP')
	version := execute(mut console, 'ver', '.')
	assert version.ok
	assert version.output.contains('0.1.0')
	status := execute(mut console, 'status', '.')
	assert status.ok
	assert status.output.contains('PTY: Unavailable')
	assert status.output.contains('VT emulation: Unavailable')
	cleared := execute(mut console, 'clear', '.')
	assert cleared.ok
	assert cleared.clear
	assert cleared.output == ''
	exited := execute(mut console, 'exit', '.')
	assert exited.ok
	assert exited.should_exit
	assert !execute(mut console, 'help extra', '.').ok
}

fn test_unknown_command_fails_honestly() {
	mut console := make_console()
	result := execute(mut console, 'run calcrsx', '.')
	assert !result.ok
	assert !result.should_exit
	assert result.intent == none
	assert result.output.contains('unknown command: run')
}

fn test_launch_intents_are_structured_and_allowlisted() {
	mut console := make_console()
	allowed := ['findit', 'textrsx', 'systemrsx', 'taskrsx', 'settingsrsx', 'calcrsx', 'clockrsx',
		'charmaprsx', 'sppm', 'diskrsx']
	for app in allowed {
		result := execute(mut console, 'launch ${app.to_upper()}', '.')
		assert result.ok
		intent := result.intent or { panic('missing intent for ${app}') }
		assert intent.kind == 'launch'
		assert intent.app == app
		decoded := json.decode(LaunchIntent, result.output) or { panic(err) }
		assert decoded.app == app
	}
	for command in ['launch ../calcrsx', 'launch calcrsx.exe', 'launch unknown',
		'launch findit extra', 'launch'] {
		result := execute(mut console, command, '.')
		assert !result.ok
		assert result.intent == none
	}
}

fn make_directory(name string) string {
	root := os.join_path(os.temp_dir(), 'rsxterm-${name}-${os.getpid()}')
	os.mkdir_all(root) or { panic(err) }
	return root
}

fn test_dir_is_sorted_quoted_and_bounded() {
	root := make_directory('listing')
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(os.join_path(root, 'z folder')) or { panic(err) }
	os.write_file(os.join_path(root, 'a file.txt'), 'x') or { panic(err) }
	mut console := make_console()
	result := execute(mut console, 'dir "${root}"', '.')
	assert result.ok
	first := result.output.index('a file.txt') or { -1 }
	second := result.output.index('z folder') or { -1 }
	assert first >= 0
	assert second > first
	assert result.output.contains('DIR "z folder"')
	assert result.output.len <= max_output_bytes
}

fn test_output_bound_preserves_utf8() {
	text := 'é'.repeat(max_output_bytes)
	bounded := limit_output(text, 128)
	assert bounded.len <= 128
	assert utf8.validate_str(bounded)
	assert bounded.ends_with('[output truncated]\n')
	assert limit_output(text, 8).len <= 8
}

fn test_bounded_line_reader() {
	root := make_directory('input')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'stdin.txt')
	os.write_file(path, 'help\r\nver') or { panic(err) }
	mut input := os.open(path) or { panic(err) }
	defer {
		input.close()
	}
	first := read_bounded_line(mut input) or { panic(err) }
	assert first.line == 'help'
	assert !first.eof
	second := read_bounded_line(mut input) or { panic(err) }
	assert second.line == 'ver'
	assert !second.eof
	third := read_bounded_line(mut input) or { panic(err) }
	assert third.eof

	long_path := os.join_path(root, 'long.txt')
	os.write_file(long_path, 'x'.repeat(max_line_bytes + 1)) or { panic(err) }
	mut long_input := os.open(long_path) or { panic(err) }
	defer {
		long_input.close()
	}
	read_bounded_line(mut long_input) or {
		assert err.msg().contains('exceeds')
		return
	}
	assert false
}
