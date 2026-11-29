// SPDX-License-Identifier: GPL-2.0-or-later
module main

import json
import os
import strings

const help_text = 'Charmaprsx ${app_version} - Unicode scalar inspection\n' +
	'Usage: charmaprsx [--json] inspect CODE\n' + '       charmaprsx [--json] range START END\n' +
	'       charmaprsx [--json] search NAME\n' + '       charmaprsx [--json] ranges\n\n' +
	'CODE accepts decimal, U+HEX, or 0xHEX. Ranges are inclusive and limited to 1024 scalars.\n' +
	'Names are curated for ASCII, Latin-1, Greek, and Cyrillic; other names are unavailable.\n' +
	'Global options: --help, --version, --json\n'

fn usage_error(message string) int {
	eprintln('charmaprsx: ${message}')
	eprintln("Try 'charmaprsx --help' for usage.")
	return 2
}

fn print_infos(infos []CodePointInfo, json_output bool) {
	if json_output {
		println(json.encode(infos))
		return
	}
	if infos.len == 0 {
		println('No curated name matches.')
		return
	}
	mut out := strings.new_builder(128)
	for info in infos {
		out.write_string(format_summary(info))
	}
	print(out.str())
}

fn run(args []string) int {
	if args.len == 1 && (args[0] == '--help' || args[0] == '-h') {
		print(help_text)
		return 0
	}
	if args.len == 1 && args[0] == '--version' {
		println('charmaprsx ${app_version} (collection ${collection_version})')
		return 0
	}
	mut json_output := false
	mut command := ''
	mut command_args := []string{}
	mut i := 0
	for i < args.len {
		match args[i] {
			'--help', '-h' {
				print(help_text)
				return 0
			}
			'--version' {
				println('charmaprsx ${app_version} (collection ${collection_version})')
				return 0
			}
			'--json' {
				json_output = true
				i++
				continue
			}
			else {
				if args[i].starts_with('--') {
					return usage_error('unknown option: ${args[i]}')
				}
				command = args[i]
				command_args = args[i + 1..].clone()
				break
			}
		}
	}
	if command == '' {
		return usage_error('inspect, range, search, or ranges is required')
	}
	match command {
		'inspect' {
			if command_args.len != 1 {
				return usage_error('inspect requires one code point')
			}
			value := parse_code_point(command_args[0]) or { return usage_error(err.msg()) }
			info := inspect(value) or { return usage_error(err.msg()) }
			if json_output {
				println(json.encode(info))
			} else {
				print(format_info(info))
			}
			return 0
		}
		'range' {
			if command_args.len != 2 {
				return usage_error('range requires START END')
			}
			start := parse_code_point(command_args[0]) or { return usage_error(err.msg()) }
			end := parse_code_point(command_args[1]) or { return usage_error(err.msg()) }
			infos := range_infos(start, end) or { return usage_error(err.msg()) }
			print_infos(infos, json_output)
			return 0
		}
		'search' {
			if command_args.len == 0 {
				return usage_error('search requires a name')
			}
			infos := search_names(command_args.join(' ')) or { return usage_error(err.msg()) }
			print_infos(infos, json_output)
			return 0
		}
		'ranges' {
			if command_args.len != 0 {
				return usage_error('ranges takes no arguments')
			}
			if json_output {
				println(json.encode(useful_ranges()))
			} else {
				for range in useful_ranges() {
					start_code := format_code(range.start) or { '' }
					end_code := format_code(range.end) or { '' }
					println('${start_code}-${end_code}\t${range.name}')
				}
			}
			return 0
		}
		else {
			return usage_error('unknown command: ${command}')
		}
	}
}

fn main() {
	exit(run(os.args[1..]))
}
