module main

import core
import os

struct Options {
mut:
	snapshot     ?string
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
				if index + 1 >= args.len {
					return error('--snapshot requires a file path')
				}
				index++
				if args[index] == '' {
					return error('--snapshot requires a non-empty file path')
				}
				options.snapshot = args[index]
			}
			else {
				return error('unknown option: ${args[index]}')
			}
		}

		index++
	}
	return options
}

fn print_help() {
	println('Usage: systemrsx [--snapshot FILE] [--json] [--help] [--version]')
	println('Without --snapshot, known versions are shown and platform fields are Unavailable.')
	println('--json emits a deterministic snapshot; unavailable fields use the string "Unavailable".')
}

fn run() int {
	options := parse_args(os.args[1..]) or {
		eprintln('systemrsx: ${err.msg()}')
		eprintln('Try systemrsx --help for usage.')
		return 2
	}
	if options.show_help {
		print_help()
		return 0
	}
	if options.show_version {
		println('Systemrsx ${version}')
		println('Spotlight collection ${collection_version}')
		return 0
	}
	snapshot := if path := options.snapshot {
		core.read_snapshot(path) or {
			eprintln('systemrsx: ${err.msg()}')
			return 1
		}
	} else {
		core.unavailable_snapshot(collection_version, collection_version, version)
	}
	if options.json_output {
		println(core.render_json(snapshot))
	} else {
		print(core.render_text(snapshot))
	}
	return 0
}
