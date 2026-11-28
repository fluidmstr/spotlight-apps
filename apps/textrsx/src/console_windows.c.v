module main

fn C.GetStdHandle(n_std_handle i32) voidptr
fn C.GetConsoleMode(handle voidptr, mode &u32) bool
fn C.SetConsoleMode(handle voidptr, mode u32) bool

fn enable_ansi_output() {
	handle := C.GetStdHandle(-11)
	mut mode := u32(0)
	if C.GetConsoleMode(handle, &mode) {
		C.SetConsoleMode(handle, mode | 0x0004)
	}
}
