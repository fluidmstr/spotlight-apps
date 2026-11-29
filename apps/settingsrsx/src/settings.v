// SPDX-License-Identifier: GPL-2.0-or-later
module main

const setting_keys = ['locale', 'theme', 'clock_24h']!
const max_config_bytes = 4096

// Settings is the complete, validated Settingsrsx schema.
pub struct Settings {
pub mut:
	locale    string
	theme     string
	clock_24h bool
}

// default_settings returns the deterministic schema defaults.
pub fn default_settings() Settings {
	return Settings{
		locale:    'en'
		theme:     'light'
		clock_24h: true
	}
}

// validate_key reports whether key belongs to the settings schema.
pub fn validate_key(key string) bool {
	return key in setting_keys
}

// normalize_value validates and canonicalizes one setting value.
pub fn normalize_value(key string, value string) !string {
	if !validate_key(key) {
		return error('unknown setting: ${key}')
	}
	normalized := value.trim_space().to_lower()
	match key {
		'locale' {
			if normalized != 'en' && normalized != 'ru' {
				return error('locale must be en or ru')
			}
		}
		'theme' {
			if normalized != 'light' && normalized != 'dark' && normalized != 'high-contrast' {
				return error('theme must be light, dark, or high-contrast')
			}
		}
		'clock_24h' {
			if normalized != 'true' && normalized != 'false' {
				return error('clock_24h must be true or false')
			}
		}
		else {}
	}

	return normalized
}

// setting_value returns one canonical value from settings.
pub fn setting_value(settings Settings, key string) !string {
	if !validate_key(key) {
		return error('unknown setting: ${key}')
	}
	return match key {
		'locale' { settings.locale }
		'theme' { settings.theme }
		'clock_24h' { settings.clock_24h.str() }
		else { '' }
	}
}

fn set_value(mut settings Settings, key string, value string) ! {
	normalized := normalize_value(key, value)!
	match key {
		'locale' { settings.locale = normalized }
		'theme' { settings.theme = normalized }
		'clock_24h' { settings.clock_24h = normalized == 'true' }
		else {}
	}
}

// parse_settings accepts only bounded, complete key=value data.
pub fn parse_settings(bytes []u8) !Settings {
	if bytes.len > max_config_bytes {
		return error('settings file exceeds ${max_config_bytes} bytes')
	}
	text := bytes.bytestr()
	if text.contains('\x00') {
		return error('settings file contains a NUL byte')
	}
	mut settings := default_settings()
	mut seen := map[string]bool{}
	for raw_line in text.split_into_lines() {
		line := raw_line.trim_right('\r').trim_space()
		if line == '' {
			continue
		}
		separator := line.index('=') or { return error('malformed settings line: ${line}') }
		key := line[..separator].trim_space()
		value := line[separator + 1..].trim_space()
		if !validate_key(key) {
			return error('unknown setting: ${key}')
		}
		if seen[key] {
			return error('duplicate setting: ${key}')
		}
		if value.contains('=') {
			return error('malformed value for ${key}')
		}
		set_value(mut settings, key, value)!
		seen[key] = true
	}
	for key in setting_keys {
		if key !in seen {
			return error('missing setting: ${key}')
		}
	}
	return settings
}

// serialize_settings emits a stable, complete configuration.
pub fn serialize_settings(settings Settings) string {
	return 'locale=${settings.locale}\ntheme=${settings.theme}\nclock_24h=${settings.clock_24h}\n'
}
