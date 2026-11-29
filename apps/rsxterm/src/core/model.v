module core

pub const max_line_bytes = 4096
pub const max_token_bytes = 1024
pub const max_tokens = 64
pub const max_history_entries = 64
pub const max_output_bytes = 16384

const truncation_marker = '[output truncated]\n'

// LaunchIntent describes an allowed application request without executing it.
pub struct LaunchIntent {
pub:
	kind string
	app  string
}

// Result is the UI-neutral outcome of one console command.
pub struct Result {
pub mut:
	ok          bool
	output      string
	should_exit bool
	clear       bool
	intent      ?LaunchIntent
}

// Console holds bounded history and the embedded version metadata.
pub struct Console {
pub mut:
	history            []string
	app_version        string
	collection_version string
}

// record_history keeps only the most recent bounded non-empty command lines.
pub fn record_history(mut console Console, line string) {
	if line == '' {
		return
	}
	if console.history.len >= max_history_entries {
		console.history.delete(0)
	}
	console.history << line
}

// limit_output truncates at a UTF-8 boundary and keeps the marker within limit.
pub fn limit_output(text string, limit int) string {
	if limit <= 0 {
		return ''
	}
	if text.len <= limit {
		return text
	}
	if truncation_marker.len >= limit {
		mut used := 0
		mut end := 0
		for character in truncation_marker.runes() {
			width := character.length_in_bytes()
			if width < 0 || used + width > limit {
				break
			}
			used += width
			end += width
		}
		return truncation_marker[..end]
	}
	prefix_limit := limit - truncation_marker.len
	mut used := 0
	mut end := 0
	for character in text.runes() {
		width := character.length_in_bytes()
		if width < 0 || used + width > prefix_limit {
			break
		}
		used += width
		end += width
	}
	return text[..end] + truncation_marker
}
