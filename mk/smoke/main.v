module main

import os

fn main() {
	text := os.read_file('mk/apps.txt') or {
		eprintln('apps: cannot read mk/apps.txt: ${err.msg()}')
		exit(1)
	}
	names := text.trim_space().split_into_lines()
	if names.len == 0 {
		eprintln('apps: empty app registry')
		exit(1)
	}
	for name in names {
		exe := os.join_path('build', 'bin', '${name}.exe')
		if !os.exists(exe) {
			eprintln('apps: missing ${exe}; run the smoke target to build first')
			exit(1)
		}
		for flag in ['--help', '--version'] {
			result := os.execute('"${exe}" ${flag}')
			if result.exit_code != 0 {
				eprintln('apps: ${name} ${flag} exited ${result.exit_code}')
				eprintln(result.output)
				exit(1)
			}
			if result.output.trim_space() == '' {
				eprintln('apps: ${name} ${flag} produced no output')
				exit(1)
			}
		}
		println('${name}: help/version ok')
	}
	println('smoke: ${names.len} apps passed')
}
