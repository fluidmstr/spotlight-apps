// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

// SettingsStore keeps stored and staged values separate. A sidecar preserves
// staging across scriptable CLI invocations without changing stored bytes.
pub struct SettingsStore {
	path string
mut:
	stored  Settings
	staged  Settings
	pending bool
}

// open_store loads and validates both stored settings and any staged sidecar.
pub fn open_store(path string) !SettingsStore {
	if path.trim_space() == '' {
		return error('configuration path is empty')
	}
	if !os.exists(path) {
		return error('configuration file does not exist: ${path}')
	}
	if !os.is_file(path) {
		return error('configuration path is not a file: ${path}')
	}
	stored := parse_settings(os.read_bytes(path)!)!
	mut staged := stored
	mut pending := false
	pending_path := path + '.pending'
	if os.exists(pending_path) {
		if !os.is_file(pending_path) {
			return error('staged settings path is not a file: ${pending_path}')
		}
		staged = parse_settings(os.read_bytes(pending_path)!)!
		pending = true
	}
	return SettingsStore{
		path:    path
		stored:  stored
		staged:  staged
		pending: pending
	}
}

// stored_settings returns the last applied values.
pub fn (store &SettingsStore) stored_settings() Settings {
	return store.stored
}

// staged_settings returns the effective values for this editing session.
pub fn (store &SettingsStore) staged_settings() Settings {
	return store.staged
}

// has_pending reports whether Apply has work to replace.
pub fn (store &SettingsStore) has_pending() bool {
	return store.pending
}

// get returns an effective staged value.
pub fn (store &SettingsStore) get(key string) !string {
	return setting_value(store.staged, key)
}

// set validates and atomically stages a value, leaving stored bytes untouched.
pub fn (mut store SettingsStore) set(key string, value string) !string {
	normalized := normalize_value(key, value)!
	mut next := store.staged
	set_value(mut next, key, normalized)!
	atomic_write_file(store.path + '.pending', serialize_settings(next).bytes())!
	store.staged = next
	store.pending = true
	return normalized
}

// cancel removes staged state without writing the stored configuration.
pub fn (mut store SettingsStore) cancel() ! {
	if !store.pending {
		return
	}
	os.rm(store.path + '.pending')!
	store.staged = store.stored
	store.pending = false
}

// apply replaces stored settings only after the staged file is durable.
pub fn (mut store SettingsStore) apply() ! {
	if !store.pending {
		return error('no staged settings to apply')
	}
	payload := serialize_settings(store.staged)
	atomic_write_file(store.path, payload.bytes())!
	os.rm(store.path + '.pending') or {
		return error('settings were replaced but staged cleanup failed: ${err.msg()}')
	}
	store.stored = store.staged
	store.pending = false
}

fn atomic_write_file(path string, payload []u8) ! {
	parent := os.dir(path)
	if !os.exists(parent) || !os.is_dir(parent) {
		return error('configuration directory does not exist: ${parent}')
	}
	if os.is_dir(path) {
		return error('configuration path is a directory: ${path}')
	}
	temp_path := '${path}.tmp-${os.getpid()}'
	defer {
		os.rm(temp_path) or {}
	}
	os.write_bytes(temp_path, payload)!
	atomic_replace(temp_path, path)!
}
