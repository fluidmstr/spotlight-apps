// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

const help_text = 'Settingsrsx ${app_version} - staged file-backed settings\n' +
	'Usage: settingsrsx --config FILE COMMAND [ARG ...]\n\n' + 'Commands:\n' +
	'  show             show stored and staged values\n' +
	'  get KEY          print one staged value\n' +
	'  set KEY VALUE    validate and stage one value\n' +
	'  apply            atomically replace the stored configuration\n' +
	'  cancel           discard staged values without changing stored bytes\n\n' +
	'Keys: locale (en/ru), theme (light/dark/high-contrast), clock_24h (true/false)\n' + 'Global options: --help, --version\n' + 'Staging is kept in FILE.pending so separate script invocations can Apply or Cancel.\n'

fn usage_error(message string) int {
	eprintln('settingsrsx: ${message}')
	eprintln("Try 'settingsrsx --help' for usage.")
	return 2
}

fn runtime_error(message string) int {
	eprintln('settingsrsx: ${message}')
	return 1
}

fn run(args []string) int {
	if args.len == 1 && (args[0] == '--help' || args[0] == '-h') {
		print(help_text)
		return 0
	}
	if args.len == 1 && args[0] == '--version' {
		println('settingsrsx ${app_version} (collection ${collection_version})')
		return 0
	}
	mut config_path := ''
	mut command := ''
	mut command_args := []string{}
	mut i := 0
	for i < args.len {
		if args[i] == '--config' {
			if config_path != '' {
				return usage_error('--config may be specified only once')
			}
			if i + 1 >= args.len {
				return usage_error('--config requires a file path')
			}
			i++
			config_path = args[i]
			i++
			continue
		}
		if args[i] == '--help' || args[i] == '-h' {
			print(help_text)
			return 0
		}
		if args[i] == '--version' {
			println('settingsrsx ${app_version} (collection ${collection_version})')
			return 0
		}
		if args[i].starts_with('--') {
			return usage_error('unknown option: ${args[i]}')
		}
		command = args[i]
		command_args = args[i + 1..].clone()
		break
	}
	if config_path == '' {
		return usage_error('--config FILE is required')
	}
	if command == '' {
		return usage_error('a command is required')
	}
	match command {
		'show' {
			if command_args.len != 0 {
				return usage_error('show takes no arguments')
			}
			store := open_store(config_path) or { return runtime_error(err.msg()) }
			print('stored:\n${serialize_settings(store.stored_settings())}')
			print('staged:\n${serialize_settings(store.staged_settings())}')
			println('pending=${store.has_pending()}')
			return 0
		}
		'get' {
			if command_args.len != 1 {
				return usage_error('get requires one key')
			}
			if !validate_key(command_args[0]) {
				return usage_error('unknown setting: ${command_args[0]}')
			}
			store := open_store(config_path) or { return runtime_error(err.msg()) }
			value := store.get(command_args[0]) or { return runtime_error(err.msg()) }
			println(value)
			return 0
		}
		'set' {
			if command_args.len != 2 {
				return usage_error('set requires a key and value')
			}
			normalized := normalize_value(command_args[0], command_args[1]) or {
				return usage_error(err.msg())
			}
			mut store := open_store(config_path) or { return runtime_error(err.msg()) }
			store.set(command_args[0], normalized) or { return runtime_error(err.msg()) }
			println('staged ${command_args[0]}=${normalized}')
			return 0
		}
		'apply' {
			if command_args.len != 0 {
				return usage_error('apply takes no arguments')
			}
			mut store := open_store(config_path) or { return runtime_error(err.msg()) }
			store.apply() or { return runtime_error(err.msg()) }
			println('applied settings to ${config_path}')
			return 0
		}
		'cancel' {
			if command_args.len != 0 {
				return usage_error('cancel takes no arguments')
			}
			mut store := open_store(config_path) or { return runtime_error(err.msg()) }
			store.cancel() or { return runtime_error(err.msg()) }
			println('cancelled; stored settings unchanged')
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
