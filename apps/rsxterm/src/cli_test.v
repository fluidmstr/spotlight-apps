module main

fn expect_usage_error(args []string) {
	parse_args(args) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn test_parse_args_defaults_and_one_shot() {
	empty := parse_args([]string{}) or { panic(err) }
	assert empty.command == none
	assert !empty.show_help
	assert !empty.show_version
	one_shot := parse_args(['--command', 'launch findit']) or { panic(err) }
	assert one_shot.command or { '' } == 'launch findit'
}

fn test_parse_args_help_and_version() {
	help := parse_args(['-h']) or { panic(err) }
	assert help.show_help
	version_args := parse_args(['--version']) or { panic(err) }
	assert version_args.show_version
}

fn test_parse_args_rejects_usage_errors() {
	expect_usage_error(['--command'])
	expect_usage_error(['--command', 'ver', '--command', 'status'])
	expect_usage_error(['--unknown'])
	expect_usage_error(['launch', 'findit'])
}
