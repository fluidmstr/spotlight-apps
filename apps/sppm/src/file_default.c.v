// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import os

fn C.open(path &char, flags i32, mode u32) i32

fn C.close(fd i32) i32

fn C.pread(fd i32, buffer voidptr, count usize, offset i64) i64

fn C.pwrite(fd i32, buffer voidptr, count usize, offset i64) i64

fn C.fsync(fd i32) i32

fn C.ftruncate(fd i32, length i64) i32

fn C.flock(fd i32, operation i32) i32

struct PosixError {
	action string
	code   int
}

fn (error PosixError) msg() string {
	return '${error.action} failed (errno ${error.code})'
}

fn (error PosixError) code() int {
	return error.code
}

fn posix_error(action string) PosixError {
	return PosixError{
		action: action
		code:   C.errno
	}
}

fn open_native_file(path string, writable bool, create_new bool) !FileHandle {
	before := if create_new {
		os.Stat{}
	} else {
		os.stat(path)!
	}
	mut flags := if writable {
		2
	} else {
		0
	}
	if create_new {
		flags |= 64 | 128
	}
	$if linux {
		flags |= 0o10000000
	} $else $if macos {
		flags |= 0o100000
	}
	fd := C.open(&char(path.str), flags, 0o600)
	if fd < 0 {
		return posix_error('opening ${path}')
	}
	after := os.stat(path) or {
		C.close(fd)
		return err
	}
	if after.get_filetype() != .regular {
		C.close(fd)
		return error('only regular file-backed images are supported: ${path}')
	}
	if !create_new
		&& (before.dev != after.dev || before.inode != after.inode || before.size != after.size) {
		C.close(fd)
		return error('image identity changed while it was opened')
	}
	return FileHandle{
		fd:           fd
		path:         path
		size:         after.size
		volume:       after.dev
		file_id:      after.inode
		writable:     writable
		allow_growth: create_new
	}
}

fn close_native_file(mut handle FileHandle) {
	if handle.fd >= 0 {
		C.close(handle.fd)
	}
}

fn sync_native_file(mut handle FileHandle) ! {
	if C.fsync(handle.fd) != 0 {
		return posix_error('flushing ${handle.path}')
	}
}

fn truncate_native_file(mut handle FileHandle, size u64) ! {
	if C.ftruncate(handle.fd, i64(size)) != 0 {
		return posix_error('truncating ${handle.path}')
	}
}

fn lock_native_file(mut handle FileHandle) ! {
	if C.flock(handle.fd, 2 | 4) != 0 {
		return posix_error('locking ${handle.path}')
	}
}

fn unlock_native_file(mut handle FileHandle) {
	if handle.locked && handle.fd >= 0 {
		C.flock(handle.fd, 8)
		handle.locked = false
	}
}

fn read_native_file(handle &FileHandle, offset u64, mut buffer []u8) ! {
	mut completed := 0
	for completed < buffer.len {
		received := C.pread(handle.fd, buffer[completed..].data, usize(buffer.len - completed), i64(
			offset + u64(completed)))
		if received <= 0 {
			return error('unexpected end of image at byte ${offset + u64(completed)}')
		}
		completed += int(received)
	}
}

fn write_native_file(mut handle FileHandle, offset u64, buffer []u8) !int {
	mut completed := 0
	for completed < buffer.len {
		written := C.pwrite(handle.fd, buffer[completed..].data, usize(buffer.len - completed), i64(
			offset + u64(completed)))
		if written <= 0 {
			return posix_error('writing ${handle.path}')
		}
		completed += int(written)
	}
	return completed
}
