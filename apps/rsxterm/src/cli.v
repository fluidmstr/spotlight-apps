module main

import core
import os

struct Options {
mut:
	command      ?string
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
			'--command' {
				if options.command != none {
					return error('--command may be specified only once')
				}
				if index + 1 >= args.len {
					return error('--command requires text')
				}
				index++
				options.command = args[index]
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
	println('Usage: rsxterm [--command TEXT] [--help] [--version]')
	println('With no --command, Rsxterm reads bounded command lines from standard input.')
	print(core.help_text)
}

fn emit_result(result core.Result) {
	if result.output != '' {
		print(result.output)
	}
	if result.clear && os.is_atty(1) > 0 {
		print('\x1b[2J\x1b[H')
	}
}

fn run_command(mut console core.Console, command string, cwd string) int {
	result := core.execute(mut console, command, cwd)
	emit_result(result)
	return if result.ok { 0 } else { 1 }
}

fn run_stream(mut console core.Console, cwd string) int {
	mut input := os.stdin()
	interactive := os.is_atty(0) > 0
	if interactive {
		println('Rsxterm ${version} — bounded command console, not a shell')
		println('Type help for commands; launch requests are intents only.')
	}
	mut failed := false
	for {
		if interactive {
			print('rsxterm:${cwd}> ')
			os.flush()
		}
		line := core.read_bounded_line(mut input) or {
			eprintln('rsxterm: ${err.msg()}')
			return 1
		}
		if line.eof {
			break
		}
		if line.line.trim_space() == '' {
			continue
		}
		result := core.execute(mut console, line.line, cwd)
		emit_result(result)
		if !result.ok {
			failed = true
		}
		if result.should_exit {
			return if failed { 1 } else { 0 }
		}
	}
	return if failed { 1 } else { 0 }
}

fn run() int {
	options := parse_args(os.args[1..]) or {
		eprintln('rsxterm: ${err.msg()}')
		eprintln('Try rsxterm --help for usage.')
		return 2
	}
	if options.show_help {
		print_help()
		return 0
	}
	if options.show_version {
		println('Rsxterm ${version}')
		println('Spotlight collection ${collection_version}')
		return 0
	}
	cwd := os.getwd()
	mut console := core.Console{
		app_version:        version
		collection_version: collection_version
	}
	if command := options.command {
		return run_command(mut console, command, cwd)
	}
	return run_stream(mut console, cwd)
}
