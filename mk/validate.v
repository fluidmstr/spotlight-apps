module main

import os

const required_fields = [
	'id',
	'name',
	'kind',
	'status',
	'entry',
	'source',
	'license',
	'delivery',
	'upstream',
]

const allowed_statuses = [
	'planned',
	'bootstrap',
	'partial',
	'ready',
	'blocked',
]

struct Contract {
	id       string
	name     string
	kind     string
	status   string
	entry    string
	source   string
	license  string
	delivery string
	upstream string
	body     string
}

fn valid_semver(value string) bool {
	if value == '' || value.contains('-') || value.contains('+') {
		return false
	}
	parts := value.split('.')
	if parts.len != 3 {
		return false
	}
	for part in parts {
		if part == '' {
			return false
		}
		if part.len > 1 && part.starts_with('0') {
			return false
		}
		for ch in part {
			if ch < `0` || ch > `9` {
				return false
			}
		}
	}
	return true
}

fn valid_collection_version(value string) bool {
	core := if value.ends_with('-dev') { value[..value.len - 4] } else { value }
	parts := core.split('.')
	if parts.len != 5 || parts[3] != '0' || parts[4] != '1' {
		return false
	}
	for part in parts[0..4] {
		if part == '' {
			return false
		}
		for ch in part {
			if ch < `0` || ch > `9` {
				return false
			}
		}
	}
	return parts[2].int() >= 1000 && parts[2].int() <= 9999
}

fn parse_contract(path string) !Contract {
	text := os.read_file(path)!
	lines := text.split_into_lines()
	if lines.len < 4 || lines[0].trim_space() != '---' {
		return error('${path}: missing opening frontmatter')
	}
	mut end := -1
	for i := 1; i < lines.len; i++ {
		if lines[i].trim_space() == '---' {
			end = i
			break
		}
	}
	if end < 0 {
		return error('${path}: missing closing frontmatter')
	}
	mut fields := map[string]string{}
	for i := 1; i < end; i++ {
		line := lines[i].trim_space()
		if line == '' || line.starts_with('#') {
			continue
		}
		separator := line.index(':') or {
			return error('${path}:${i + 1}: invalid frontmatter field')
		}
		key := line[..separator].trim_space()
		value := line[separator + 1..].trim_space()
		if key !in required_fields {
			return error('${path}:${i + 1}: unknown field ${key}')
		}
		if key in fields {
			return error('${path}:${i + 1}: duplicate field ${key}')
		}
		if value == '' {
			return error('${path}:${i + 1}: empty field ${key}')
		}
		fields[key] = value
	}
	for key in required_fields {
		if key !in fields {
			return error('${path}: missing field ${key}')
		}
	}
	body := lines[end + 1..].join('\n').trim_space()
	if body == '' {
		return error('${path}: empty contract body')
	}
	return Contract{
		id:       fields['id']
		name:     fields['name']
		kind:     fields['kind']
		status:   fields['status']
		entry:    fields['entry']
		source:   fields['source']
		license:  fields['license']
		delivery: fields['delivery']
		upstream: fields['upstream']
		body:     body
	}
}

fn validate_contract(path string, expected_id string) !Contract {
	contract := parse_contract(path)!
	if contract.id != expected_id {
		return error('${path}: id ${contract.id} does not match directory ${expected_id}')
	}
	if contract.entry != '${expected_id}.exe' {
		return error('${path}: entry must be ${expected_id}.exe')
	}
	if contract.source != 'src/' {
		return error('${path}: source must be src/')
	}
	if contract.status !in allowed_statuses {
		return error('${path}: invalid status ${contract.status}')
	}
	if contract.delivery !in ['native', 'upstream'] {
		return error('${path}: invalid delivery ${contract.delivery}')
	}
	if contract.delivery == 'native' && contract.upstream != 'null' {
		return error('${path}: native app must use upstream: null')
	}
	if contract.delivery == 'upstream'
		&& (!contract.upstream.starts_with('https://') && !contract.upstream.starts_with('http://')) {
		return error('${path}: upstream app requires an HTTP(S) URL')
	}
	sections := ['## Purpose', '## Non-goals', '## Dependencies', '## First acceptance test']
	mut previous := -1
	for section in sections {
		position := contract.body.index(section) or {
			return error('${path}: missing section ${section}')
		}
		if position <= previous {
			return error('${path}: required sections are out of order')
		}
		previous = position
	}
	declaration := contract.body[..contract.body.index('## Purpose') or { 0 }].trim_space()
	if declaration == '' || declaration.starts_with('##') {
		return error('${path}: missing declaration before Purpose')
	}
	return contract
}

fn validate_app(root string, name string) ! {
	app_dir := os.join_path(root, 'apps', name)
	contract := validate_contract(os.join_path(app_dir, 'app.md'), name)!
	if !os.is_dir(os.join_path(app_dir, 'src')) {
		return error('${name}: missing src/ directory')
	}
	version_path := os.join_path(app_dir, 'VERSION')
	version := os.read_file(version_path)!.trim_space()
	if !valid_semver(version) {
		return error('${version_path}: expected stable SemVer MAJOR.MINOR.PATCH')
	}
	if !contract.body.contains('`${version}`') {
		return error('${name}: app.md must record SemVer ${version}')
	}
	if contract.status == 'planned' {
		return error('${name}: implemented app cannot remain planned')
	}
}

fn app_names(root string) ![]string {
	text := os.read_file(os.join_path(root, 'mk', 'apps.txt'))!
	mut names := []string{}
	for line in text.split_into_lines() {
		name := line.trim_space()
		if name != '' && !name.starts_with('#') {
			if name in names {
				return error('mk/apps.txt: duplicate app ${name}')
			}
			for ch in name {
				if !((ch >= `a` && ch <= `z`) || (ch >= `0` && ch <= `9`) || ch == `-`) {
					return error('mk/apps.txt: invalid app slug ${name}')
				}
			}
			names << name
		}
	}
	if names.len == 0 {
		return error('mk/apps.txt: empty app registry')
	}
	return names
}

fn validate_repo(root string) !int {
	collection := os.read_file(os.join_path(root, 'VERSION'))!.trim_space()
	if !valid_collection_version(collection) {
		return error('VERSION: invalid collection version ${collection}')
	}
	names := app_names(root)!
	for name in names {
		validate_app(root, name)!
	}
	return names.len
}

fn main() {
	root := if os.args.len > 1 { os.args[1] } else { '.' }
	count := validate_repo(root) or {
		eprintln('apps: validation failed: ${err.msg()}')
		exit(1)
	}
	println('validated ${count} app contracts and SemVer files')
}
