module main

import core
import os
import strconv

struct Options {
mut:
	snapshot     ?string
	process_id   ?u64
	json_output  bool
	show_help    bool
	show_version bool
}

fn parse_args(args []string) !Options {
	mut options := Options{}
	mut index := 0
	for index < args.len {
		match args[index] {
			'--help', '-h' {
				options.show_help = true
			}
			'--version' {
				options.show_version = true
			}
			'--json' {
				options.json_output = true
			}
			'--snapshot' {
				if options.snapshot != none {
					return error('--snapshot may be specified only once')
				}
				if index + 1 >= args.len || args[index + 1] == '' {
					return error('--snapshot requires a non-empty file path')
				}
				index++
				options.snapshot = args[index]
			}
			'--process' {
				if options.process_id != none {
					return error('--process may be specified only once')
				}
				if index + 1 >= args.len {
					return error('--process requires a positive PID')
				}
				index++
				process_id := strconv.parse_uint(args[index], 10, 64) or {
					return error('--process requires a positive numeric PID')
				}
				if process_id == 0 {
					return error('--process requires a positive numeric PID')
				}
				options.process_id = process_id
			}
			'--kill', '--terminate', '--debug', 'kill', 'terminate', 'debug' {
				return error('read-only viewer refuses process control: ${args[index]}')
			}
			else {
				return error('unknown option: ${args[index]}')
			}
		}

		index++
	}
	if options.snapshot == none && !options.show_help && !options.show_version {
		return error('--snapshot is required')
	}
	return options
}

fn print_help() {
	println('Usage: taskrsx --snapshot FILE [--json] [--process PID] [--help] [--version]')
	println('Taskrsx is a read-only process/thread snapshot viewer.')
	println('Missing metrics are Unavailable; process control and debugging are not supported.')
}

fn run() int {
	options := parse_args(os.args[1..]) or {
		eprintln('taskrsx: ${err.msg()}')
		eprintln('Try taskrsx --help for usage.')
		return 2
	}
	if options.show_help {
		print_help()
		return 0
	}
	if options.show_version {
		println('Taskrsx ${version}')
		println('Spotlight collection ${collection_version}')
		return 0
	}
	path := options.snapshot or { return 2 }
	snapshot := core.read_snapshot(path) or {
		eprintln('taskrsx: ${err.msg()}')
		return 1
	}
	selected := core.filter_snapshot(snapshot, options.process_id) or {
		eprintln('taskrsx: ${err.msg()}')
		return 1
	}
	if options.json_output {
		println(core.render_json(selected))
	} else {
		print(core.render_text(selected))
	}
	return 0
}
