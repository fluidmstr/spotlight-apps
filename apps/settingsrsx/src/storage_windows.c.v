// SPDX-License-Identifier: GPL-2.0-or-later
module main

fn C.MoveFileExW(existing &u16, replacement &u16, flags u32) bool

// atomic_replace uses write-through replacement so existing files are not
// deleted before the new file is moved into place.
pub fn atomic_replace(temp_path string, path string) ! {
	flags := u32(0x1 | 0x8)
	if !C.MoveFileExW(temp_path.to_wide(), path.to_wide(), flags) {
		return error('atomic replacement failed for ${path}')
	}
}
