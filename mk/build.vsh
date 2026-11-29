#!/usr/bin/env -S v

// Spotlight Apps build dispatcher for native host and PE-core applications.
// Usage: v run mk/build.vsh -- <target>
import os

fn v_exe() string {
	return '"${@VEXE}"'
}

fn app_names() []string {
	text := os.read_file('mk/apps.txt') or {
		eprintln('apps: cannot read mk/apps.txt: ${err.msg()}')
		exit(1)
	}
	return text.trim_space().split_into_lines()
}

fn run(args []string) {
	println('> ${v_exe()} ${args.join(' ')}')
	result := os.execute('${v_exe()} ${args.join(' ')}')
	if result.output != '' {
		print(result.output)
	}
	if result.exit_code != 0 {
		eprintln('apps: command failed with exit code ${result.exit_code}')
		exit(result.exit_code)
	}
}

fn build_app(name string) {
	os.mkdir_all('build/bin') or { exit(1) }
	source_dir := os.join_path('apps', name, 'src')
	if !os.is_dir(source_dir) {
		eprintln('apps: missing ${source_dir}')
		exit(1)
	}
	exe := os.join_path('build', 'bin', '${name}.exe')
	if os.is_dir(os.join_path(source_dir, 'core')) {
		main_path := os.join_path(source_dir, 'main.v')
		mut extras := []string{}
		for file in os.ls(source_dir) or { []string{} } {
			if file.ends_with('.v') && !file.ends_with('_test.v') && file != 'main.v' {
				extras << os.join_path(source_dir, file)
			}
		}
		if extras.len == 0 {
			run(['-o', exe, main_path])
		} else {
			run(['-o', exe, '-file-list', extras.join(','), main_path])
		}
	} else {
		run(['-o', exe, source_dir])
	}
}

fn test_app(name string) {
	run(['test', 'apps/${name}/src'])
}

fn print_version(names []string) {
	collection := os.read_file('VERSION') or {
		eprintln('apps: cannot read VERSION: ${err.msg()}')
		exit(1)
	}
	println('collection ${collection.trim_space()}')
	for name in names {
		path := 'apps/${name}/VERSION'
		if !os.exists(path) {
			eprintln('apps: missing ${path}')
			exit(1)
		}
		version := os.read_file(path) or {
			eprintln('apps: cannot read ${path}: ${err.msg()}')
			exit(1)
		}
		println('${name} ${version.trim_space()}')
	}
}

fn main() {
	mut args := os.args[1..].clone()
	if args.len > 0 && args[0] == '--' {
		args = args[1..].clone()
	}
	target := if args.len > 0 { args[0] } else { 'all' }
	names := app_names()
	match target {
		'test-apps', 'test' {
			for name in names {
				test_app(name)
			}
			run(['test', 'mk'])
		}
		'fmt' {
			mut fmt_args := ['fmt', '-verify', 'mk', 'mk/smoke']
			for name in names {
				fmt_args << 'apps/${name}/src'
			}
			run(fmt_args)
		}
		'all' {
			for name in names {
				build_app(name)
			}
		}
		'smoke' {
			for name in names {
				build_app(name)
			}
			run(['run', 'mk/smoke/main.v'])
		}
		'validate' {
			run(['run', 'mk/validate.v'])
		}
		'version' {
			print_version(names)
		}
		'bump' {
			run(['run', 'mk/version.v', '--', 'bump'])
		}
		'tag' {
			run(['run', 'mk/version.v', '--', 'tag'])
		}
		'list' {
			for name in names {
				println(name)
			}
		}
		'clean' {
			os.rmdir_all('build') or {}
		}
		else {
			if target in names {
				build_app(target)
			} else if target.starts_with('test-') && target[5..] in names {
				test_app(target[5..])
			} else {
				eprintln('unknown target: ${target}')
				eprintln('targets: all smoke validate version bump tag list test-apps test-<app> fmt clean')
				eprintln('apps: ${names.join(' ')}')
				exit(2)
			}
		}
	}
}
