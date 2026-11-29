// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

const help_text = 'Calcrsx ${app_version} - safe recursive-descent calculator\n' +
	'Usage: calcrsx [--locale en|ru] [--] EXPRESSION\n' +
	'       calcrsx [--locale en|ru] --line\n\n' +
	'Operators: +
	-
	* / %, parentheses, and unary signs.\n' +
	'Line commands: locale en|ru, result, clear, help, quit.\n' +
	'Global options: --help, --version\n' +
	'Errors clear any previous result and return exit code 1.\n'

fn usage_error(message string) int {
	eprintln('calcrsx: ${message}')
	eprintln("Try 'calcrsx --help' for usage.")
	return 2
}

fn print_calculation(result Calculation, locale Locale) int {
	if result.ok() {
		println(format_value(result.value, locale))
		return 0
	}
	eprintln('calcrsx: ${result.error_code()}: ${result.error_text()}')
	return 1
}

fn line_mode(initial_locale Locale) int {
	mut state := CalculatorState{
		locale: initial_locale
	}
	mut failed := false
	for {
		line := os.input_opt('') or { break }
		trimmed := line.trim_space()
		if trimmed == '' {
			continue
		}
		match trimmed {
			'quit', 'exit' {
				break
			}
			'help' {
				println('Commands: locale en|ru, result, clear, help, quit')
				continue
			}
			'clear' {
				state.clear_result()
				println('result cleared')
				continue
			}
			'result' {
				value := state.result() or {
					println('result unavailable')
					continue
				}
				println('result=${format_value(value, state.locale)}')
				continue
			}
			else {}
		}

		if trimmed.starts_with('locale ') {
			locale := parse_locale(trimmed['locale '.len..]) or {
				eprintln('calcrsx: ${err.msg()}')
				return 2
			}
			state.locale = locale
			println('locale=${locale}')
			continue
		}
		result := state.submit(line)
		if result.ok() {
			println('result=${format_value(result.value, state.locale)}')
		} else {
			eprintln('calcrsx: ${result.error_code()}: ${result.error_text()}')
			failed = true
		}
	}
	return if failed { 1 } else { 0 }
}

fn run(args []string) int {
	if args.len == 1 && (args[0] == '--help' || args[0] == '-h') {
		print(help_text)
		return 0
	}
	if args.len == 1 && args[0] == '--version' {
		println('calcrsx ${app_version} (collection ${collection_version})')
		return 0
	}
	mut locale := Locale.en
	mut line := false
	mut expression_args := []string{}
	mut i := 0
	for i < args.len {
		match args[i] {
			'--help', '-h' {
				print(help_text)
				return 0
			}
			'--version' {
				println('calcrsx ${app_version} (collection ${collection_version})')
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
			'--line' {
				line = true
				i++
				continue
			}
			'--' {
				expression_args = args[i + 1..].clone()
				break
			}
			else {
				if args[i].starts_with('--') {
					return usage_error('unknown option: ${args[i]}')
				}
				expression_args = args[i..].clone()
				break
			}
		}
	}
	if line {
		if expression_args.len != 0 {
			return usage_error('--line does not accept an expression')
		}
		return line_mode(locale)
	}
	if expression_args.len == 0 {
		return usage_error('an expression or --line is required')
	}
	return print_calculation(evaluate(expression_args.join(' '), locale), locale)
}

fn main() {
	exit(run(os.args[1..]))
}
