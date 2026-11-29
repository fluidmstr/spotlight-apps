// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os
import strconv
import time

const help_text = 'Clockrsx ${app_version} - clock, calendar, and monotonic timer\n' +
	'Usage: clockrsx [--locale en|ru] now\n' +
	'       clockrsx [--locale en|ru] calendar [YEAR MONTH]\n' +
	'       clockrsx [--locale en|ru] timer DURATION\n\n' +
	'Durations: positive ns/ms/s/m/h/d values, optionally compound (1h2m3s).\n' + 'Host time is read only by now, calendar without arguments, or timer.\n' + 'Global options: --help, --version\n'

fn usage_error(message string) int {
	eprintln('clockrsx: ${message}')
	eprintln("Try 'clockrsx --help' for usage.")
	return 2
}

fn runtime_error(message string) int {
	eprintln('clockrsx: ${message}')
	return 1
}

fn host_datetime() CivilDateTime {
	now := time.now().local()
	return create_datetime(now.year, now.month, now.day, now.hour, now.minute, now.second) or {
		panic('host returned an invalid civil time: ${err.msg()}')
	}
}

fn wait_for_completion(mut timer Timer) ! {
	for {
		observation := timer.poll()!
		if observation.event == .completed {
			return
		}
		mut sleep_ns := observation.remaining_ns
		if sleep_ns > u64(100_000_000) {
			sleep_ns = u64(100_000_000)
		}
		if sleep_ns > 0 {
			time.sleep(time.Duration(i64(sleep_ns)))
		}
	}
}

fn run(args []string) int {
	if args.len == 1 && (args[0] == '--help' || args[0] == '-h') {
		print(help_text)
		return 0
	}
	if args.len == 1 && args[0] == '--version' {
		println('clockrsx ${app_version} (collection ${collection_version})')
		return 0
	}
	mut locale := Locale.en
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
				println('clockrsx ${app_version} (collection ${collection_version})')
				return 0
			}
			'--locale' {
				if i + 1 >= args.len {
					return usage_error('--locale requires en or ru')
				}
				i++
				locale = parse_locale(args[i]) or { return usage_error(err.msg()) }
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
		return usage_error('now, calendar, or timer is required')
	}
	match command {
		'now' {
			if command_args.len != 0 {
				return usage_error('now takes no arguments')
			}
			value := host_datetime()
			formatted := format_datetime(value, locale) or { return runtime_error(err.msg()) }
			println('${formatted} (host local time)')
			return 0
		}
		'calendar' {
			if command_args.len != 0 && command_args.len != 2 {
				return usage_error('calendar accepts either no arguments or YEAR MONTH')
			}
			if command_args.len == 0 {
				value := host_datetime()
				print(format_month(value.date.year, value.date.month, locale) or {
					return runtime_error(err.msg())
				})
				return 0
			}
			year := strconv.atoi(command_args[0]) or {
				return usage_error('invalid year: ${command_args[0]}')
			}
			month := strconv.atoi(command_args[1]) or {
				return usage_error('invalid month: ${command_args[1]}')
			}
			print(format_month(year, month, locale) or { return runtime_error(err.msg()) })
			return 0
		}
		'timer' {
			if command_args.len != 1 {
				return usage_error('timer requires one duration')
			}
			duration := parse_duration(command_args[0]) or { return usage_error(err.msg()) }
			clock := SystemMonotonicClock{}
			mut timer := start_timer(clock, duration) or { return runtime_error(err.msg()) }
			wait_for_completion(mut timer) or { return runtime_error(err.msg()) }
			println('timer completed: ${format_duration(duration, locale)}')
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
