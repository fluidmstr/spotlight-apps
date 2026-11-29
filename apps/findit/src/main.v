module main

import os
import core

const version = $embed_file('@DIR/../VERSION').to_string().trim_space()
const collection_version = $embed_file('@DIR/../../../VERSION').to_string().trim_space()

fn editor_command() !string {
	if configured := os.getenv_opt('TEXTRSX') {
		if configured != '' {
			return configured
		}
	}
	exe_dir := os.dir(os.executable())
	sibling := os.join_path(exe_dir, 'textrsx.exe')
	if os.exists(sibling) {
		return sibling
	}
	if os.exists_in_system_path('textrsx') {
		return 'textrsx'
	}
	return error('Textrsx was not found; set TEXTRSX or place textrsx.exe next to findit.exe')
}

fn launch_editor(editor string, target string) int {
	force_line := os.getenv('FINDIT_FORCE_LINE') != ''
	if !force_line && os.is_atty(0) > 0 {
		status := os.execute('"${editor}" "${target}"')
		return status.exit_code
	}
	mut input := ''
	for {
		line := os.input_opt('') or { break }
		input += line + '\n'
	}
	input_path := os.join_path(os.temp_dir(), 'findit-editor-input-${os.getpid()}.txt')
	os.write_file(input_path, input) or {
		eprintln('findit: cannot create editor input: ${err.msg()}')
		return 1
	}
	$if windows {
		command := 'cmd.exe /C ""${editor}" --line "${target}" < "${input_path}""'
		status := os.execute(command)
		os.rm(input_path) or {}
		return status.exit_code
	} $else {
		escaped_editor := editor.replace('"', '\\"')
		escaped_target := target.replace('"', '\\"')
		escaped_input := input_path.replace('"', '\\"')
		command := "sh -c \"\"${escaped_editor}\" --line \"${escaped_target}\" < \"${escaped_input}\"\""
		status := os.execute(command)
		os.rm(input_path) or {}
		return status.exit_code
	}
}

fn show_result(result core.Result) int {
	if result.output != '' {
		print(result.output)
	}
	if result.action == 'edit' {
		editor := editor_command() or {
			eprintln('findit: ${err.msg()}')
			return 1
		}
		eprintln('findit: launching ${editor} ${result.target}')
		status := launch_editor(editor, result.target)
		if status != 0 {
			eprintln('findit: Textrsx exited with ${status}')
			return status
		}
	}
	if !result.ok {
		return 1
	}
	return 0
}

fn interactive(cwd string, mut settings core.Settings) int {
	println('Findit ${version} — local file manager, not a system shell')
	println('Type help for commands; commands are entered without a findit prefix.')
	mut current := cwd
	for {
		line := os.input_opt('findit:${current}> ') or { break }
		tokens := core.split_command(line)
		if tokens.len == 0 {
			continue
		}
		if tokens[0].to_lower() == 'rm' && !settings.assume_yes && !tokens[1..].contains('-y') {
			println('Remove targets: ${tokens[1..].join(' ')}')
			answer := os.input('Permanent delete? [y/N] ').to_lower().trim_space()
			if answer != 'y' && answer != 'yes' {
				println('cancelled')
				continue
			}
			settings.assume_yes = true
		}
		result := core.execute(line, current, settings)
		current = result.cwd
		settings.assume_yes = false
		code := show_result(result)
		if result.should_exit {
			return code
		}
	}
	return 0
}

fn main() {
	mut cwd := os.getwd()
	mut settings := core.Settings{}
	mut args := os.args[1..].clone()
	mut i := 0
	for i < args.len {
		match args[i] {
			'--yes' {
				settings.assume_yes = true
			}
			'--overwrite' {
				settings.overwrite = true
			}
			'--cwd' {
				if i + 1 >= args.len {
					eprintln('findit: --cwd requires a path')
					exit(2)
				}
				i++
				cwd = core.resolve_path(cwd, args[i])
				if !os.exists(cwd) || !os.is_dir(cwd) {
					eprintln('findit: not a directory: ${cwd}')
					exit(2)
				}
			}
			'--version' {
				println('Findit ${version} (collection ${collection_version})')
				exit(0)
			}
			'--help', '-h' {
				println('Usage: findit [--cwd PATH] [--yes] [--overwrite] [--version] [COMMAND ...]')
				println('With no command, Findit opens its interactive console.')
				println(core.execute('help', cwd, settings).output)
				exit(0)
			}
			else {
				break
			}
		}

		i++
	}
	if i < args.len {
		result := core.execute_tokens(args[i..], cwd, settings)
		exit(show_result(result))
	}
	exit(interactive(cwd, mut settings))
}
