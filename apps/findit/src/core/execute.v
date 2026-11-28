module core

import os

// Settings controls explicit destructive/overwrite consent for one command.
pub struct Settings {
pub mut:
	overwrite  bool
	assume_yes bool
}

// Result is the UI-neutral outcome of one Findit console command.
pub struct Result {
pub mut:
	ok          bool
	output      string
	cwd         string
	should_exit bool
	action      string
	target      string
}

const help_text = 'Findit console commands:\n' +
	'  pwd                 print the current directory\n' +
	'  ls [-l] [-a] [PATH] list directory entries\n' + '  cd [PATH]           change directory\n' +
	'  cp [-f] SRC... DST  copy files or directories\n' +
	'  mv [-f] SRC... DST  move files or directories\n' +
	'  rm [-r] [-y] PATH   remove files or directories\n' +
	'  mkdir PATH...       create directories\n' +
	'  touch PATH...       create or update files\n' + '  cat PATH...         print file bytes\n' +
	'  find [PATH] PATTERN find paths by shell-style pattern\n' +
	'  edit PATH           open .txt/.md in Textrsx\n' + '  help                show this help\n' +
	'  exit                leave Findit\n' +
	'\nCommands are entered directly at the prompt; no "findit" prefix is used.\n'

fn failed(message string, cwd string) Result {
	return Result{
		ok:     false
		output: 'error: ${message}\n'
		cwd:    cwd
	}
}

fn parse_ls_args(args []string) !(bool, bool, []string) {
	mut long := false
	mut hidden := false
	mut paths := []string{}
	for arg in args {
		if arg == '-l' || arg == '-la' || arg == '-al' {
			long = true
			hidden = true
		} else if arg == '-a' {
			hidden = true
		} else if arg.starts_with('-') {
			return error('unknown ls option: ${arg}')
		} else {
			paths << arg
		}
	}
	return long, hidden, paths
}

fn parse_force_args(args []string) !(bool, []string) {
	mut force := false
	mut paths := []string{}
	for arg in args {
		if arg == '-f' {
			force = true
		} else if arg.starts_with('-') {
			return error('unknown option: ${arg}')
		} else {
			paths << arg
		}
	}
	return force, paths
}

fn parse_remove_args(args []string) !(bool, bool, []string) {
	mut recursive := false
	mut yes := false
	mut paths := []string{}
	for arg in args {
		if arg == '-r' || arg == '-R' {
			recursive = true
		} else if arg == '-y' {
			yes = true
		} else if arg.starts_with('-') {
			return error('unknown rm option: ${arg}')
		} else {
			paths << arg
		}
	}
	return recursive, yes, paths
}

// execute runs one console command line against cwd. Filesystem work lives in
// commands.v; this function only parses the small command language.
pub fn execute(line string, cwd string, settings Settings) Result {
	return execute_tokens(split_command(line), cwd, settings)
}

// execute_tokens is the argument-vector form used by one-shot CLI calls.
pub fn execute_tokens(tokens []string, cwd string, settings Settings) Result {
	if tokens.len == 0 {
		return Result{
			ok:  true
			cwd: cwd
		}
	}
	command := tokens[0].to_lower()
	args := tokens[1..]
	mut result := Result{
		ok:  true
		cwd: cwd
	}
	match command {
		'pwd' {
			if args.len != 0 {
				return failed('pwd takes no arguments', cwd)
			}
			result.output = cwd + '\n'
		}
		'help' {
			result.output = help_text
		}
		'exit', 'quit' {
			result.should_exit = true
		}
		'cd' {
			if args.len > 1 {
				return failed('cd takes at most one path', cwd)
			}
			input := if args.len == 0 { os.home_dir() } else { args[0] }
			target := resolve_path(cwd, input)
			if !os.exists(target) || !os.is_dir(target) {
				return failed('not a directory: ${target}', cwd)
			}
			result.cwd = os.real_path(target)
			result.output = result.cwd + '\n'
		}
		'ls' {
			long, hidden, paths := parse_ls_args(args) or { return failed(err.msg(), cwd) }
			if paths.len > 1 {
				return failed('ls accepts at most one path in this slice', cwd)
			}
			target := resolve_path(cwd, if paths.len == 0 { '.' } else { paths[0] })
			if !os.exists(target) || !os.is_dir(target) {
				return failed('not a directory: ${target}', cwd)
			}
			result.output = list_dir(target, long, hidden) or { return failed(err.msg(), cwd) }
		}
		'cp', 'mv' {
			force, paths := parse_force_args(args) or { return failed(err.msg(), cwd) }
			if paths.len < 2 {
				return failed('${command} requires sources and a destination', cwd)
			}
			destination := resolve_path(cwd, paths[paths.len - 1])
			mut sources := []string{}
			for path in paths[..paths.len - 1] {
				sources << resolve_path(cwd, path)
			}
			overwrite := settings.overwrite || force
			if command == 'cp' {
				result.output = copy_paths(sources, destination, overwrite) or {
					return failed(err.msg(), cwd)
				}
			} else {
				result.output = move_paths(sources, destination, overwrite) or {
					return failed(err.msg(), cwd)
				}
			}
		}
		'rm' {
			recursive, yes, paths := parse_remove_args(args) or { return failed(err.msg(), cwd) }
			if !settings.assume_yes && !yes {
				return failed('rm requires -y or interactive confirmation', cwd)
			}
			mut resolved := []string{}
			for path in paths {
				resolved << resolve_path(cwd, path)
			}
			result.output = remove_paths(resolved, recursive) or { return failed(err.msg(), cwd) }
		}
		'mkdir' {
			if args.len == 0 {
				return failed('mkdir requires at least one path', cwd)
			}
			mut paths := []string{}
			for path in args {
				paths << resolve_path(cwd, path)
			}
			result.output = make_dirs(paths) or { return failed(err.msg(), cwd) }
		}
		'touch' {
			if args.len == 0 {
				return failed('touch requires at least one path', cwd)
			}
			mut paths := []string{}
			for path in args {
				paths << resolve_path(cwd, path)
			}
			result.output = touch_files(paths) or { return failed(err.msg(), cwd) }
		}
		'cat' {
			if args.len == 0 {
				return failed('cat requires at least one path', cwd)
			}
			mut paths := []string{}
			for path in args {
				paths << resolve_path(cwd, path)
			}
			result.output = cat_files(paths) or { return failed(err.msg(), cwd) }
		}
		'find' {
			if args.len < 1 || args.len > 2 {
				return failed('find accepts [PATH] PATTERN', cwd)
			}
			root := resolve_path(cwd, if args.len == 2 { args[0] } else { '.' })
			pattern := if args.len == 2 { args[1] } else { args[0] }
			if !os.exists(root) || !os.is_dir(root) {
				return failed('not a directory: ${root}', cwd)
			}
			result.output = find_files(root, pattern) or { return failed(err.msg(), cwd) }
		}
		'edit' {
			if args.len != 1 {
				return failed('edit requires one .txt or .md path', cwd)
			}
			target := resolve_path(cwd, args[0])
			validate_text_target(target) or { return failed(err.msg(), cwd) }
			result.action = 'edit'
			result.target = target
			result.output = target + '\n'
		}
		else {
			return failed('unknown command: ${command} (type help)', cwd)
		}
	}

	return result
}
