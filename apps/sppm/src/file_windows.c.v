// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

fn C.GetFileType(handle voidptr) u32

fn C.GetFileInformationByHandle(handle voidptr, information voidptr) bool

fn C.FlushFileBuffers(handle voidptr) bool

fn C.SetFilePointer(handle voidptr, distance i32, distance_high &i32, move_method u32) u32

fn C.SetEndOfFile(handle voidptr) bool

fn C.LockFile(handle voidptr, offset_low u32, offset_high u32, bytes_low u32, bytes_high u32) bool

fn C.UnlockFile(handle voidptr, offset_low u32, offset_high u32, bytes_low u32, bytes_high u32) bool

fn C.CloseHandle(handle voidptr) bool

struct WindowsFileInfo {
	volume u64
	file   u64
	size   u64
}

struct WindowsError {
	action string
	code   u32
}

fn (error WindowsError) msg() string {
	return '${error.action} failed (Windows error ${error.code})'
}

fn (error WindowsError) code() int {
	return int(error.code)
}

fn windows_error(action string) WindowsError {
	return WindowsError{
		action: action
		code:   u32(C.GetLastError())
	}
}

fn windows_file_info(handle voidptr) !WindowsFileInfo {
	if C.GetFileType(handle) != 1 {
		return error('target is not a regular disk file')
	}
	mut raw := []u32{len: 13}
	if !C.GetFileInformationByHandle(handle, raw.data) {
		return windows_error('file identity query')
	}
	return WindowsFileInfo{
		volume: u64(raw[7])
		file:   (u64(raw[11]) << 32) | u64(raw[12])
		size:   (u64(raw[8]) << 32) | u64(raw[9])
	}
}

fn windows_open(path string, access u32, share u32, creation u32) !voidptr {
	handle := C.CreateFileW(path.to_wide(), access, share, unsafe { nil }, creation, 0x80,
		unsafe { nil })
	if isnil(handle) || handle == C.INVALID_HANDLE_VALUE {
		return error('opening ${path} failed (Windows error ${u32(C.GetLastError())})')
	}
	return handle
}

fn open_native_file(path string, writable bool, create_new bool) !FileHandle {
	if create_new {
		handle := windows_open(path, 0xc0000000, 0, 1)!
		information := windows_file_info(handle)!
		return FileHandle{
			native:       handle
			path:         path
			size:         information.size
			volume:       information.volume
			file_id:      information.file
			writable:     true
			allow_growth: true
		}
	}
	preflight := windows_open(path, 0x80000000, 3, 3)!
	preflight_info := windows_file_info(preflight)!
	if writable {
		handle := windows_open(path, 0xc0000000, 1, 3) or {
			C.CloseHandle(preflight)
			return err
		}
		information := windows_file_info(handle) or {
			C.CloseHandle(handle)
			C.CloseHandle(preflight)
			return err
		}
		C.CloseHandle(preflight)
		if information.volume != preflight_info.volume || information.file != preflight_info.file
			|| information.size != preflight_info.size {
			C.CloseHandle(handle)
			return error('image identity changed while it was opened')
		}
		return FileHandle{
			native:   handle
			path:     path
			size:     information.size
			volume:   information.volume
			file_id:  information.file
			writable: true
		}
	}
	return FileHandle{
		native:  preflight
		path:    path
		size:    preflight_info.size
		volume:  preflight_info.volume
		file_id: preflight_info.file
	}
}

fn close_native_file(mut handle FileHandle) {
	if !isnil(handle.native) && handle.native != C.INVALID_HANDLE_VALUE {
		C.CloseHandle(handle.native)
	}
}

fn sync_native_file(mut handle FileHandle) ! {
	if !C.FlushFileBuffers(handle.native) {
		return windows_error('flushing ${handle.path}')
	}
}

fn truncate_native_file(mut handle FileHandle, size u64) ! {
	mut high := i32(size >> 32)
	result := C.SetFilePointer(handle.native, i32(size & 0xffffffff), &high, 0)
	if result == u32(0xffffffff) {
		code := C.GetLastError()
		if code != 0 {
			return windows_error('truncating ${handle.path}')
		}
	}
	if !C.SetEndOfFile(handle.native) {
		return windows_error('truncating ${handle.path}')
	}
}

fn lock_native_file(mut handle FileHandle) ! {
	low := u32(handle.size & 0xffffffff)
	high := u32(handle.size >> 32)
	if !C.LockFile(handle.native, 0, 0, low, high) {
		return windows_error('locking ${handle.path}')
	}
}

fn unlock_native_file(mut handle FileHandle) {
	if handle.locked && !isnil(handle.native) {
		C.UnlockFile(handle.native, 0, 0, u32(handle.size & 0xffffffff), u32(handle.size >> 32))
		handle.locked = false
	}
}

fn read_native_file(handle &FileHandle, offset u64, mut buffer []u8) ! {
	mut completed := 0
	for completed < buffer.len {
		chunk := if buffer.len - completed > 1024 * 1024 {
			1024 * 1024
		} else {
			buffer.len - completed
		}
		position := offset + u64(completed)
		mut high := i32(position >> 32)
		result := C.SetFilePointer(handle.native, i32(position & 0xffffffff), &high, 0)
		if result == u32(0xffffffff) && C.GetLastError() != 0 {
			return windows_error('reading ${handle.path}')
		}
		mut received := u32(0)
		if !C.ReadFile(handle.native, buffer[completed..].data, u32(chunk), &received,
			unsafe { nil }) {
			return windows_error('reading ${handle.path}')
		}
		if received == 0 {
			return error('unexpected end of image at byte ${position}')
		}
		completed += int(received)
	}
}

fn write_native_file(mut handle FileHandle, offset u64, buffer []u8) !int {
	mut completed := 0
	for completed < buffer.len {
		chunk := if buffer.len - completed > 1024 * 1024 {
			1024 * 1024
		} else {
			buffer.len - completed
		}
		position := offset + u64(completed)
		mut high := i32(position >> 32)
		result := C.SetFilePointer(handle.native, i32(position & 0xffffffff), &high, 0)
		if result == u32(0xffffffff) && C.GetLastError() != 0 {
			return windows_error('writing ${handle.path}')
		}
		mut written := u32(0)
		if !C.WriteFile(handle.native, buffer[completed..].data, u32(chunk), &written,
			unsafe { nil }) {
			return windows_error('writing ${handle.path}')
		}
		if written == 0 {
			return error('zero-byte write at image byte ${position}')
		}
		completed += int(written)
	}
	return completed
}
