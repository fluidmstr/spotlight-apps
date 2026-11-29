module core

import json
import os
import strings

pub const help_text = 'Rsxterm command console:\n' +
	'  help                 show this command list\n' +
	'  ver                  show app and collection versions\n' +
	'  status               show console and platform availability\n' +
	'  dir [PATH]           list one directory in stable order\n' +
	'  clear                request a host screen clear\n' +
	'  exit                 leave the console\n' +
	'  launch APP           return a structured intent for an allowed app\n' +
	'\nAllowed launch apps: findit, textrsx, systemrsx, taskrsx, settingsrsx,\n' +
	'  calcrsx, clockrsx, charmaprsx, sppm, diskrsx\n' +
	'Launch intents are never executed by Rsxterm.\n'

fn failed(message string) Result {
	return Result{
		ok:     false
		output: limit_output('error: ${message}\n', max_output_bytes)
	}
}

fn version_or_unavailable(value string) string {
	return if value.trim_space() == '' { 'Unavailable' } else { value }
}

fn resolve_path(cwd string, input string) string {
	if input == '' {
		return cwd
	}
	expanded := os.expand_tilde_to_home(input)
	if os.is_abs_path(expanded) {
		return os.norm_path(expanded)
	}
	return os.norm_path(os.join_path(cwd, expanded))
}

fn directory_output(path string) !string {
	mut names := os.ls(path)!
	names.sort()
	mut output := strings.new_builder(512)
	for name in names {
		kind := if os.is_dir(os.join_path(path, name)) { 'DIR' } else { 'FILE' }
		line := '${kind} ${json.encode(name)}\n'
		if output.len + line.len > max_output_bytes - truncation_marker.len {
			output.write_string(truncation_marker)
			break
		}
		output.write_string(line)
	}
	return output.str()
}

fn allowed_launch(app string) bool {
	return match app {
		'findit', 'textrsx', 'systemrsx', 'taskrsx', 'settingsrsx', 'calcrsx', 'clockrsx',
		'charmaprsx', 'sppm', 'diskrsx' {
			true
		}
		else {
			false
		}
	}
}

// execute runs one bounded command line and records it in console history.
pub fn execute(mut console Console, line string, cwd string) Result {
	if line.len <= max_line_bytes && line != '' {
		record_history(mut console, line)
	}
	tokens := tokenize(line) or { return failed(err.msg()) }
	if tokens.len == 0 {
		return Result{
			ok: true
		}
	}
	command := tokens[0].to_lower()
	args := tokens[1..]
	mut result := Result{
		ok: true
	}
	match command {
		'help' {
			if args.len != 0 {
				return failed('help takes no arguments')
			}
			result.output = help_text
		}
		'ver' {
			if args.len != 0 {
				return failed('ver takes no arguments')
			}
			result.output = 'Rsxterm ${version_or_unavailable(console.app_version)}\n' +
				'Spotlight collection ${version_or_unavailable(console.collection_version)}\n'
		}
		'status' {
			if args.len != 0 {
				return failed('status takes no arguments')
			}
			result.output = 'Mode: bounded command console\n' + 'Working directory: ${cwd}\n' +
				'Process launch: Unavailable (intent-only)\n' + 'PTY: Unavailable\n' + 'VT emulation: Unavailable\n'
		}
		'dir' {
			if args.len > 1 {
				return failed('dir accepts at most one path')
			}
			input := if args.len == 1 { args[0] } else { '.' }
			result.output = directory_output(resolve_path(cwd, input)) or {
				return failed(err.msg())
			}
		}
		'clear' {
			if args.len != 0 {
				return failed('clear takes no arguments')
			}
			result.clear = true
		}
		'exit' {
			if args.len != 0 {
				return failed('exit takes no arguments')
			}
			result.should_exit = true
		}
		'launch' {
			if args.len != 1 {
				return failed('launch requires exactly one allowed app id')
			}
			app := args[0].to_lower()
			if !allowed_launch(app) {
				return failed('launch is not allowed for: ${args[0]}')
			}
			intent := LaunchIntent{
				kind: 'launch'
				app:  app
			}
			result.intent = intent
			result.output = json.encode(intent) + '\n'
		}
		else {
			return failed('unknown command: ${tokens[0]} (type help)')
		}
	}

	result.output = limit_output(result.output, max_output_bytes)
	return result
}
