module core

import os
import strings
import time

// list_dir renders a stable directory listing. Long mode includes an entry
// kind and byte size; directories always end with a separator.
pub fn list_dir(path string, long bool, show_hidden bool) !string {
	names := os.ls(path)!
	mut visible := []string{}
	for name in names {
		if show_hidden || !name.starts_with('.') {
			visible << name
		}
	}
	visible.sort()
	mut out := strings.new_builder(256)
	for name in visible {
		full := os.join_path(path, name)
		is_dir := os.is_dir(full)
		if long {
			kind := if is_dir { 'd' } else { '-' }
			size := if is_dir { u64(0) } else { os.file_size(full) }
			suffix := if is_dir { os.path_separator } else { '' }
			out.write_string('${kind} ${size} ${name}${suffix}\n')
		} else {
			suffix := if is_dir { os.path_separator } else { '' }
			out.write_string('${name}${suffix}\n')
		}
	}
	return out.str()
}

fn same_path(a string, b string) bool {
	$if windows {
		return a.to_lower() == b.to_lower()
	} $else {
		return a == b
	}
}

fn path_is_within(path string, parent string) bool {
	$if windows {
		return path.to_lower().starts_with(parent.to_lower() + os.path_separator)
	} $else {
		return path.starts_with(parent + os.path_separator)
	}
}

fn resolved_target(source string, destination string, multiple bool) !string {
	if multiple && (!os.exists(destination) || !os.is_dir(destination)) {
		return error('destination must be an existing directory for multiple sources')
	}
	if os.is_dir(destination) {
		return os.join_path(destination, os.file_name(source))
	}
	return destination
}

fn validate_copy_source(source string, destination string) ! {
	source_real := os.real_path(source)
	destination_real := os.real_path(destination)
	if os.is_dir(source_real) && (same_path(source_real, destination_real)
		|| path_is_within(destination_real, source_real)) {
		return error('cannot copy a directory into itself')
	}
}

// copy_paths copies files or directory trees. Existing targets are refused
// unless overwrite is explicitly enabled.
pub fn copy_paths(sources []string, destination string, overwrite bool) !string {
	if sources.len == 0 {
		return error('cp requires at least one source')
	}
	mut out := strings.new_builder(256)
	for source in sources {
		if !os.exists(source) {
			return error('source does not exist: ${source}')
		}
		target := resolved_target(source, destination, sources.len > 1)!
		validate_copy_source(source, target)!
		if os.exists(target) && !overwrite {
			return error('target already exists: ${target}')
		}
		os.cp_all(source, target, overwrite)!
		out.write_string('${source} -> ${target}\n')
	}
	return out.str()
}

// move_paths renames or moves files/directories without overwriting by default.
pub fn move_paths(sources []string, destination string, overwrite bool) !string {
	if sources.len == 0 {
		return error('mv requires at least one source')
	}
	mut out := strings.new_builder(256)
	for source in sources {
		if !os.exists(source) {
			return error('source does not exist: ${source}')
		}
		target := resolved_target(source, destination, sources.len > 1)!
		validate_copy_source(source, target)!
		if os.exists(target) && !overwrite {
			return error('target already exists: ${target}')
		}
		os.mv(source, target, overwrite: overwrite)!
		out.write_string('${source} -> ${target}\n')
	}
	return out.str()
}

// remove_paths removes files or directory trees. The caller must obtain any
// interactive confirmation before invoking this core operation.
pub fn remove_paths(paths []string, recursive bool) !string {
	if paths.len == 0 {
		return error('rm requires at least one path')
	}
	mut out := strings.new_builder(256)
	for path in paths {
		if is_remove_root(path) {
			return error('refusing to remove a filesystem root or home directory: ${path}')
		}
		if !os.exists(path) {
			return error('path does not exist: ${path}')
		}
		if os.is_dir(path) {
			if !recursive {
				return error('directory requires -r: ${path}')
			}
			os.rmdir_all(path)!
		} else {
			os.rm(path)!
		}
		out.write_string('removed ${path}\n')
	}
	return out.str()
}

// make_dirs creates each requested directory, including parents.
pub fn make_dirs(paths []string) !string {
	if paths.len == 0 {
		return error('mkdir requires at least one path')
	}
	mut out := strings.new_builder(128)
	for path in paths {
		os.mkdir_all(path)!
		out.write_string('created ${path}\n')
	}
	return out.str()
}

// touch_files creates empty files or updates existing timestamps.
pub fn touch_files(paths []string) !string {
	if paths.len == 0 {
		return error('touch requires at least one path')
	}
	mut out := strings.new_builder(128)
	for path in paths {
		if os.exists(path) {
			now := time.now().unix()
			os.utime(path, now, now)!
		} else {
			os.write_file(path, '')!
		}
		out.write_string('touched ${path}\n')
	}
	return out.str()
}

// cat_files returns file bytes in order without decoding or newline conversion.
pub fn cat_files(paths []string) !string {
	if paths.len == 0 {
		return error('cat requires at least one path')
	}
	mut out := strings.new_builder(256)
	for path in paths {
		if os.is_dir(path) {
			return error('path is a directory: ${path}')
		}
		bytes := os.read_bytes(path)!
		out.write_string(bytes.bytestr())
	}
	return out.str()
}

fn glob_match(path string, pattern string) bool {
	mut value := path
	mut pat := pattern
	$if windows {
		value = value.to_lower().replace('\\', '/')
		pat = pat.replace('\\', '/').to_lower()
	}
	mut pi := 0
	mut si := 0
	mut star := -1
	mut retry := 0
	for si < value.len {
		if pi < pat.len && (pat[pi] == `?` || pat[pi] == value[si]) {
			pi++
			si++
		} else if pi < pat.len && pat[pi] == `*` {
			star = pi
			retry = si
			pi++
		} else if star >= 0 {
			pi = star + 1
			retry++
			si = retry
		} else {
			return false
		}
	}
	for pi < pat.len && pat[pi] == `*` {
		pi++
	}
	return pi == pat.len
}

fn walk_find(root string, relative string, pattern string, depth int, mut out strings.Builder) ! {
	if depth > 64 {
		return error('find exceeded the directory depth limit')
	}
	names := os.ls(root)!
	for name in names {
		full := os.join_path(root, name)
		rel := if relative == '' { name } else { os.join_path(relative, name) }
		if glob_match(rel, pattern) || glob_match(full, pattern) {
			out.write_string('${full}\n')
		}
		if os.is_dir(full) {
			walk_find(full, rel, pattern, depth + 1, mut out)!
		}
	}
}

// find_files walks below root with a bounded depth and returns sorted matches.
// It is intentionally a name/path search, not content search.
pub fn find_files(root string, pattern string) !string {
	if pattern == '' {
		return error('find requires a pattern')
	}
	mut out := strings.new_builder(256)
	walk_find(root, '', pattern, 0, mut out)!
	mut lines := out.str().split_into_lines()
	lines.sort()
	mut sorted := strings.new_builder(256)
	for path in lines {
		sorted.write_string('${path}\n')
	}
	return sorted.str()
}

// validate_text_target enforces Textrsx's deliberately narrow file association.
pub fn validate_text_target(path string) ! {
	ext := os.file_name(path).to_lower()
	if !ext.ends_with('.txt') && !ext.ends_with('.md') {
		return error('unsupported text type: ${path}')
	}
	if !os.exists(path) {
		return error('file does not exist: ${path}')
	}
}
