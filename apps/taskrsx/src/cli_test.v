module main

fn expect_usage_error(args []string) {
	parse_args(args) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn test_parse_snapshot_filter_and_json() {
	options := parse_args(['--snapshot', 'tasks.json', '--process', '20', '--json']) or {
		panic(err)
	}
	assert options.snapshot or { '' } == 'tasks.json'
	assert options.process_id or { 0 } == 20
	assert options.json_output
}

fn test_parse_help_and_version_without_snapshot() {
	assert (parse_args(['--help']) or { panic(err) }).show_help
	assert (parse_args(['--version']) or { panic(err) }).show_version
}

fn test_parse_usage_errors() {
	expect_usage_error([]string{})
	expect_usage_error(['--snapshot'])
	expect_usage_error(['--snapshot', 'tasks.json', '--process', '0'])
	expect_usage_error(['--snapshot', 'tasks.json', '--process', 'abc'])
	expect_usage_error(['--snapshot', 'tasks.json', '--unknown'])
}

fn test_read_only_command_refusal() {
	for args in [
		['--snapshot', 'tasks.json', '--kill', '20'],
		['--snapshot', 'tasks.json', '--terminate', '20'],
		['--snapshot', 'tasks.json', '--debug'],
		['--snapshot', 'tasks.json', 'kill'],
	] {
		parse_args(args) or {
			assert err.msg().contains('read-only')
			continue
		}
		assert false
	}
}
