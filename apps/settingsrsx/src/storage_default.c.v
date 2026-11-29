// SPDX-License-Identifier: GPL-2.0-or-later
module main

import os

// atomic_replace uses the host rename operation, which replaces files on POSIX.
pub fn atomic_replace(temp_path string, path string) ! {
	os.rename(temp_path, path)!
}
