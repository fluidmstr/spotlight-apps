module main

fn expect_usage_error(args []string) {
	parse_args(args) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn test_parse_snapshot_and_json_options() {
	options := parse_args(['--snapshot', 'system.json', '--json']) or { panic(err) }
	assert options.snapshot or { '' } == 'system.json'
	assert options.json_output
}

fn test_parse_help_and_version() {
	assert (parse_args(['--help']) or { panic(err) }).show_help
	assert (parse_args(['--version']) or { panic(err) }).show_version
}

fn test_parse_usage_errors() {
	expect_usage_error(['--snapshot'])
	expect_usage_error(['--snapshot', ''])
	expect_usage_error(['--snapshot', 'a', '--snapshot', 'b'])
	expect_usage_error(['--unknown'])
	expect_usage_error(['system.json'])
}
