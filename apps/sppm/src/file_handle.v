// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import os

struct FileHandle {
mut:
	native       voidptr
	fd           int
	path         string
	size         u64
	volume       u64
	file_id      u64
	writable     bool
	allow_growth bool
	locked       bool
}

fn (mut handle FileHandle) close() {
	if handle.locked {
		unlock_native_file(mut handle)
	}
	close_native_file(mut handle)
	handle.native = unsafe { nil }
	handle.fd = -1
}

fn (mut handle FileHandle) sync() ! {
	if !handle.writable {
		return error('refusing to sync a read-only image')
	}
	sync_native_file(mut handle)!
}

fn (mut handle FileHandle) truncate(size u64) ! {
	if !handle.writable || !handle.allow_growth {
		return error('refusing to truncate an image or read-only file')
	}
	truncate_native_file(mut handle, size)!
	handle.size = size
}

fn (mut handle FileHandle) lock() ! {
	if !handle.writable {
		return error('refusing to lock a read-only image for writing')
	}
	if handle.locked {
		return
	}
	lock_native_file(mut handle)!
	handle.locked = true
}

fn (mut handle FileHandle) read_at(offset u64, mut buffer []u8) ! {
	if offset > handle.size || u64(buffer.len) > handle.size - offset {
		return error('read outside image bounds at byte ${offset}')
	}
	read_native_file(handle, offset, mut buffer)!
}

fn (mut handle FileHandle) write_at(offset u64, buffer []u8) !int {
	if !handle.writable {
		return error('refusing to write through a read-only handle')
	}
	if offset > handle.size || (!handle.allow_growth && u64(buffer.len) > handle.size - offset) {
		return error('write outside image bounds at byte ${offset}')
	}
	if offset > ~u64(0) - u64(buffer.len) {
		return error('write offset overflow')
	}
	written := write_native_file(mut handle, offset, buffer)!
	if offset + u64(written) > handle.size {
		handle.size = offset + u64(written)
	}
	return written
}

fn open_existing_file(path string, writable bool) !FileHandle {
	if path.len == 0 {
		return error('image path is empty')
	}
	validate_existing_path(path)!
	return open_native_file(path, writable, false)
}

fn create_new_file(path string) !FileHandle {
	if path.len == 0 {
		return error('output path is empty')
	}
	if os.exists(path) || os.is_link(path) {
		return error('refusing to overwrite existing file: ${path}')
	}
	return open_native_file(path, true, true)
}

fn validate_existing_path(path string) ! {
	$if windows {
		normalized := path.replace('/', '\\')
		if normalized.starts_with('\\\\.\\') || normalized.starts_with('\\\\?\\') {
			return error('device and extended paths are not regular image files: ${path}')
		}
		base := normalized.split('\\').last().split('.')[0].to_upper()
		if base in ['CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6',
			'COM7', 'COM8', 'COM9', 'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8',
			'LPT9'] {
			return error('DOS device paths are not regular image files: ${path}')
		}
	}
	if os.is_link(path) {
		return error('symbolic links are not supported as image files: ${path}')
	}
	metadata := os.stat(path)!
	if metadata.get_filetype() != .regular {
		return error('only regular file-backed images are supported: ${path}')
	}
}
