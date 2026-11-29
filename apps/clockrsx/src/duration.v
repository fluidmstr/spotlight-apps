// SPDX-License-Identifier: GPL-2.0-or-later
module main

const max_duration_ns = u64(9_223_372_036_854_775_807)

// parse_duration accepts positive compound values such as 1h2m3s and 250ms.
pub fn parse_duration(text string) !u64 {
	input := text.trim_space()
	if input == '' {
		return error('duration must not be empty')
	}
	mut pos := 0
	mut total := u64(0)
	mut components := 0
	for pos < input.len {
		if input[pos] < `0` || input[pos] > `9` {
			return error('duration requires a non-negative number at position ${pos + 1}')
		}
		mut amount := u64(0)
		for pos < input.len && input[pos] >= `0` && input[pos] <= `9` {
			digit := u64(input[pos] - `0`)
			if amount > (max_duration_ns - digit) / 10 {
				return error('duration is too large')
			}
			amount = amount * 10 + digit
			pos++
		}
		unit_start := pos
		for pos < input.len && ((input[pos] >= `a` && input[pos] <= `z`)
			|| (input[pos] >= `A` && input[pos] <= `Z`)) {
			pos++
		}
		unit := input[unit_start..pos].to_lower()
		multiplier := match unit {
			'ns' { u64(1) }
			'ms' { u64(1_000_000) }
			's' { u64(1_000_000_000) }
			'm' { u64(60_000_000_000) }
			'h' { u64(3_600_000_000_000) }
			'd' { u64(86_400_000_000_000) }
			else { return error('unknown duration unit: ${unit}') }
		}

		if amount > max_duration_ns / multiplier {
			return error('duration is too large')
		}
		part := amount * multiplier
		if total > max_duration_ns - part {
			return error('duration is too large')
		}
		total += part
		components++
	}
	if components == 0 || total == 0 {
		return error('duration must be greater than zero')
	}
	return total
}

fn english_unit(amount u64, singular string, plural string) string {
	return if amount == 1 { singular } else { plural }
}

fn russian_unit(amount u64, singular string, few string, many string) string {
	last_two := amount % 100
	last := amount % 10
	if last_two >= 11 && last_two <= 14 {
		return many
	}
	if last == 1 {
		return singular
	}
	if last >= 2 && last <= 4 {
		return few
	}
	return many
}

// format_duration renders nonzero units with English or Russian plurals.
pub fn format_duration(duration_ns u64, locale Locale) string {
	if duration_ns == 0 {
		return if locale == .en { '0 seconds' } else { '0 секунд' }
	}
	mut remaining := duration_ns
	days := remaining / u64(86_400_000_000_000)
	remaining %= u64(86_400_000_000_000)
	hours := remaining / u64(3_600_000_000_000)
	remaining %= u64(3_600_000_000_000)
	minutes := remaining / u64(60_000_000_000)
	remaining %= u64(60_000_000_000)
	seconds := remaining / u64(1_000_000_000)
	remaining %= u64(1_000_000_000)
	milliseconds := remaining / u64(1_000_000)
	remaining %= u64(1_000_000)
	microseconds := remaining / u64(1_000)
	nanoseconds := remaining % u64(1_000)
	mut parts := []string{}
	if locale == .en {
		if days > 0 {
			parts << '${days} ${english_unit(days, 'day', 'days')}'
		}
		if hours > 0 {
			parts << '${hours} ${english_unit(hours, 'hour', 'hours')}'
		}
		if minutes > 0 {
			parts << '${minutes} ${english_unit(minutes, 'minute', 'minutes')}'
		}
		if seconds > 0 {
			parts << '${seconds} ${english_unit(seconds, 'second', 'seconds')}'
		}
		if milliseconds > 0 {
			parts << '${milliseconds} ${english_unit(milliseconds, 'millisecond', 'milliseconds')}'
		}
		if microseconds > 0 {
			parts << '${microseconds} ${english_unit(microseconds, 'microsecond', 'microseconds')}'
		}
		if nanoseconds > 0 {
			parts << '${nanoseconds} ${english_unit(nanoseconds, 'nanosecond', 'nanoseconds')}'
		}
	} else {
		if days > 0 {
			parts << '${days} ${russian_unit(days, 'день', 'дня', 'дней')}'
		}
		if hours > 0 {
			parts << '${hours} ${russian_unit(hours, 'час', 'часа', 'часов')}'
		}
		if minutes > 0 {
			parts << '${minutes} ${russian_unit(minutes, 'минута', 'минуты',
				'минут')}'
		}
		if seconds > 0 {
			parts << '${seconds} ${russian_unit(seconds, 'секунда', 'секунды',
				'секунд')}'
		}
		if milliseconds > 0 {
			parts << '${milliseconds} ${russian_unit(milliseconds, 'миллисекунда',
				'миллисекунды', 'миллисекунд')}'
		}
		if microseconds > 0 {
			parts << '${microseconds} ${russian_unit(microseconds, 'микросекунда',
				'микросекунды', 'микросекунд')}'
		}
		if nanoseconds > 0 {
			parts << '${nanoseconds} ${russian_unit(nanoseconds, 'наносекунда',
				'наносекунды', 'наносекунд')}'
		}
	}
	return parts.join(' ')
}
