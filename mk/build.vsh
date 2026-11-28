#!/usr/bin/env -S v

// Spotlight Apps build dispatcher for native console-first applications.
// Usage: v run mk/build.vsh -- <target>
import os

fn v_exe() string {
	return '"${@VEXE}"'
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
	source := if name == 'textrsx' { 'apps/${name}/src' } else { 'apps/${name}/src/main.v' }
	run(['-o', 'build/bin/${name}.exe', source])
}

fn test_app(name string) {
	run(['test', 'apps/${name}/src'])
}

fn main() {
	mut args := os.args[1..].clone()
	if args.len > 0 && args[0] == '--' {
		args = args[1..].clone()
	}
	target := if args.len > 0 { args[0] } else { 'all' }
	match target {
		'findit' {
			build_app('findit')
		}
		'textrsx' {
			build_app('textrsx')
		}
		'test-findit' {
			test_app('findit')
		}
		'test-textrsx' {
			test_app('textrsx')
		}
		'test-apps', 'test' {
			test_app('findit')
			test_app('textrsx')
		}
		'fmt' {
			run(['fmt', '-verify', 'apps/findit/src', 'apps/textrsx/src'])
		}
		'all' {
			build_app('findit')
			build_app('textrsx')
		}
		'clean' {
			os.rmdir_all('build') or {}
		}
		else {
			eprintln('unknown target: ${target}')
			eprintln('targets: all findit textrsx test-findit test-textrsx test-apps test fmt clean')
			exit(2)
		}
	}
}
