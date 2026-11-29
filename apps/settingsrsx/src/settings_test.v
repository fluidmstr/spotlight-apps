// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

fn make_settings_root(name string) string {
	root := os.join_path(os.temp_dir(), 'settingsrsx-${name}-${os.getpid()}')
	os.rmdir_all(root) or {}
	os.mkdir_all(root) or { panic(err) }
	return root
}

fn initial_bytes() []u8 {
	return 'locale=en\r\ntheme=light\r\nclock_24h=true\r\n'.bytes()
}

fn test_settings_round_trip_and_version_embedding() {
	original := Settings{
		locale:    'ru'
		theme:     'high-contrast'
		clock_24h: false
	}
	parsed := parse_settings(serialize_settings(original).bytes())!
	assert parsed == original
	assert app_version == '0.1.0'
	root_version := os.join_path(os.dir(@FILE), '../../../VERSION')
	assert collection_version == os.read_file(root_version)!.trim_space()
}

fn test_set_apply_and_reload_preserve_schema() {
	root := make_settings_root('apply')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'settings.conf')
	os.write_bytes(path, initial_bytes())!
	mut store := open_store(path)!
	store.set('locale', 'ru')!
	store.set('theme', 'dark')!
	store.set('clock_24h', 'false')!
	assert store.has_pending()
	assert os.read_bytes(path)! == initial_bytes()
	store.apply()!
	assert !store.has_pending()
	assert !os.exists(path + '.pending')
	reloaded := open_store(path)!
	assert reloaded.stored_settings() == store.staged_settings()
	assert reloaded.get('locale')! == 'ru'
	assert reloaded.get('theme')! == 'dark'
	assert reloaded.get('clock_24h')! == 'false'
}

fn test_cancel_preserves_exact_stored_bytes() {
	root := make_settings_root('cancel')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'settings.conf')
	original := initial_bytes()
	os.write_bytes(path, original)!
	mut store := open_store(path)!
	store.set('theme', 'dark')!
	store.cancel()!
	assert os.read_bytes(path)! == original
	assert !os.exists(path + '.pending')
	reloaded := open_store(path)!
	assert reloaded.get('theme')! == 'light'
	assert !reloaded.has_pending()
}

fn test_invalid_keys_and_values_preserve_all_bytes() {
	root := make_settings_root('invalid')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'settings.conf')
	original := initial_bytes()
	os.write_bytes(path, original)!
	mut store := open_store(path)!
	store.set('locale', 'ru')!
	pending := os.read_bytes(path + '.pending')!
	store.set('unknown', 'value') or { assert err.msg().contains('unknown setting') }
	store.set('theme', 'blue') or { assert err.msg().contains('theme must be') }
	store.set('clock_24h', 'yes') or { assert err.msg().contains('clock_24h must be') }
	assert os.read_bytes(path)! == original
	assert os.read_bytes(path + '.pending')! == pending
}

fn test_malformed_and_incomplete_configs_are_rejected() {
	cases := [
		'locale=en\ntheme=light\n',
		'locale=en\nlocale=ru\ntheme=light\nclock_24h=true\n',
		'locale=en\ntheme=neon\nclock_24h=true\n',
		'locale=en\ntheme=light\nclock_24h=maybe\n',
		'locale=en\ntheme=light\nclock_24h=true\nunknown=x\n',
		'not a setting\n',
	]
	for text in cases {
		parse_settings(text.bytes()) or {
			assert err.msg().len > 0
			continue
		}
		assert false, 'malformed configuration was accepted: ${text}'
	}
	parse_settings('x'.repeat(max_config_bytes + 1).bytes()) or {
		assert err.msg().contains('exceeds')
		return
	}
	assert false
}

fn test_missing_config_and_apply_without_staging_are_errors() {
	root := make_settings_root('missing')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'settings.conf')
	open_store(path) or {
		assert err.msg().contains('does not exist')
		return
	}
	assert false
}

fn test_apply_without_pending_changes_is_an_error() {
	root := make_settings_root('no-staging')
	defer {
		os.rmdir_all(root) or {}
	}
	path := os.join_path(root, 'settings.conf')
	original := initial_bytes()
	os.write_bytes(path, original)!
	mut store := open_store(path)!
	store.apply() or {
		assert err.msg().contains('no staged settings')
		return
	}
	assert false
}
