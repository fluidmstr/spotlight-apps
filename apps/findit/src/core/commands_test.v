module core

import os

fn make_test_root(name string) string {
	root := os.join_path(os.temp_dir(), 'findit-${name}-${os.getpid()}')
	os.rmdir_all(root) or {}
	os.mkdir_all(root) or { panic(err) }
	return root
}

fn test_split_command_preserves_quoted_paths() {
	tokens := split_command('cp "folder one/a b.txt" \'folder two/c d.txt\'')
	assert tokens.len == 3
	assert tokens[0] == 'cp'
	assert tokens[1] == 'folder one/a b.txt'
	assert tokens[2] == 'folder two/c d.txt'
}

fn test_execute_pwd_cd_and_ls() {
	root := make_test_root('navigate')
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(os.join_path(root, 'sub'))!
	os.write_file(os.join_path(root, 'sub', 'hello.txt'), 'hello')!
	result := execute('cd sub', root, Settings{})
	assert result.ok
	assert result.cwd == os.real_path(os.join_path(root, 'sub'))
	assert execute('pwd', result.cwd, Settings{}).output == result.cwd + '\n'
	listing := execute('ls -l', result.cwd, Settings{})
	assert listing.ok
	assert listing.output.contains('hello.txt')
}

fn test_copy_refuses_overwrite_and_preserves_bytes() {
	root := make_test_root('copy')
	defer {
		os.rmdir_all(root) or {}
	}
	source := os.join_path(root, 'source.bin')
	target := os.join_path(root, 'target.bin')
	expected := [u8(0x48), 0x00, 0x49, 0x0d, 0x0a]
	os.write_bytes(source, expected)!
	first := execute('cp "${source}" "${target}"', root, Settings{})
	assert first.ok
	actual := os.read_bytes(target)!
	assert actual == expected
	second := execute('cp "${source}" "${target}"', root, Settings{})
	assert !second.ok
	assert second.output.contains('already exists')
	assert os.read_bytes(target)! == expected
	forced := execute('cp -f "${source}" "${target}"', root, Settings{})
	assert forced.ok
}

fn test_recursive_copy_and_move_collision() {
	root := make_test_root('tree')
	defer {
		os.rmdir_all(root) or {}
	}
	source := os.join_path(root, 'source')
	destination := os.join_path(root, 'destination')
	os.mkdir_all(os.join_path(source, 'nested'))!
	os.write_file(os.join_path(source, 'nested', 'a.md'), '# title\n')!
	copied := execute('cp "${source}" "${destination}"', root, Settings{})
	assert copied.ok
	assert os.read_file(os.join_path(destination, 'nested', 'a.md'))! == '# title\n'
	os.write_file(os.join_path(root, 'existing'), 'keep')!
	moved := execute('mv "${source}" "${root}/existing"', root, Settings{})
	assert !moved.ok
	assert os.exists(os.join_path(source, 'nested', 'a.md'))
	assert os.read_file(os.join_path(root, 'existing'))! == 'keep'
}

fn test_mkdir_touch_cat_and_remove() {
	root := make_test_root('basic')
	defer {
		os.rmdir_all(root) or {}
	}
	created := execute('mkdir "new dir"', root, Settings{})
	assert created.ok
	file := os.join_path(root, 'new dir', 'note.txt')
	touched := execute('touch "${file}"', root, Settings{})
	assert touched.ok
	os.write_bytes(file, [u8(0x41), 0x0d, 0x0a, 0x42])!
	cat := execute('cat "${file}"', root, Settings{})
	assert cat.ok
	assert cat.output == 'A\r\nB'
	refused := execute('rm -y "${root}/new dir"', root, Settings{})
	assert !refused.ok
	assert refused.output.contains('requires -r')
	removed := execute('rm -r -y "${root}/new dir"', root, Settings{})
	assert removed.ok
	assert !os.exists(os.join_path(root, 'new dir'))
	assert is_remove_root('')
}

fn test_find_and_text_association() {
	root := make_test_root('find')
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(os.join_path(root, 'docs'))!
	os.write_file(os.join_path(root, 'docs', 'readme.md'), '# hello\n')!
	os.write_file(os.join_path(root, 'docs', 'note.txt'), 'text\n')!
	found := execute('find "*.md"', root, Settings{})
	assert found.ok, found.output
	assert found.output.contains('readme.md')
	assert !found.output.contains('note.txt')
	edit := execute('edit "docs/readme.md"', root, Settings{})
	assert edit.ok
	assert edit.action == 'edit'
	assert edit.target == os.join_path(root, 'docs', 'readme.md')
	unsupported := execute('edit "docs/readme.bin"', root, Settings{})
	assert !unsupported.ok
}
