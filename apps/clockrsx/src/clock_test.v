// SPDX-License-Identifier: GPL-2.0-or-later
module main

struct FakeClock {
mut:
	nanos u64
}

fn (clock &FakeClock) now_nanos() u64 {
	return clock.nanos
}

fn test_calendar_leap_years_and_weekdays() {
	assert is_leap_year(2024)
	assert is_leap_year(2000)
	assert !is_leap_year(1900)
	assert !is_leap_year(2100)
	assert days_in_month(2024, 2)! == 29
	assert days_in_month(2023, 2)! == 28
	assert day_of_week(create_date(2000, 1, 1)!)! == 5
	assert day_of_week(create_date(2024, 2, 29)!)! == 3
	create_date(2023, 2, 29) or { return }
	assert false
}

fn test_calendar_localized_formatting() {
	date := create_date(2024, 2, 29)!
	assert format_date(date, .en)! == 'Thursday, 29 February 2024'
	assert format_date(date, .ru)! == 'Четверг, 29 февраля 2024'
	value := create_datetime(2024, 2, 29, 9, 5, 3)!
	assert format_datetime(value, .en)!.ends_with('09:05:03')
	grid := format_month(2024, 2, .en)!
	assert grid.starts_with('February 2024\nMon Tue Wed Thu Fri Sat Sun\n')
	assert grid.contains('29')
}

fn test_duration_parsing_and_localized_plurals() {
	assert parse_duration('1h2m3s')! == u64(3_723_000_000_000)
	assert parse_duration('250ms')! == u64(250_000_000)
	assert format_duration(u64(90_000_000_000), .en) == '1 minute 30 seconds'
	assert format_duration(u64(90_000_000_000), .ru) == '1 минута 30 секунд'
	assert format_duration(u64(2_000_000_000), .ru) == '2 секунды'
	assert format_duration(u64(5_000_000_000), .ru) == '5 секунд'
	for invalid in ['', '0s', '-1s', '1', '1w', '1s junk', '999999999999999999999h'] {
		parse_duration(invalid) or { continue }
		assert false, 'accepted invalid duration: ${invalid}'
	}
}

fn test_timer_deadline_and_exactly_once_completion() {
	mut fake := FakeClock{
		nanos: 100
	}
	mut timer := start_timer(&fake, 2_000_000_000)!
	fake.nanos = 2_000_000_099
	before := timer.poll()!
	assert before.state == .running
	assert before.event == .none
	assert before.remaining_ns == 1
	fake.nanos = 2_000_000_100
	at_deadline := timer.poll()!
	assert at_deadline.state == .completed
	assert at_deadline.event == .completed
	assert timer.completion_count() == 1
	fake.nanos = 9_000_000_000
	after := timer.poll()!
	assert after.state == .completed
	assert after.event == .none
	assert timer.completion_count() == 1
}

fn test_timer_cancel_before_deadline() {
	mut fake := FakeClock{
		nanos: 10
	}
	mut timer := start_timer(&fake, 100)!
	fake.nanos = 50
	timer.cancel()!
	fake.nanos = 1000
	observation := timer.poll()!
	assert observation.state == .cancelled
	assert observation.event == .none
	assert timer.completion_count() == 0
	timer.cancel() or { return }
	assert false
}

fn test_invalid_timer_duration() {
	mut fake := FakeClock{
		nanos: 10
	}
	start_timer(&fake, 0) or {
		assert err.msg().contains('greater than zero')
		return
	}
	assert false
}

fn test_timer_rejects_clock_regression() {
	mut fake := FakeClock{
		nanos: 10
	}
	mut timer := start_timer(&fake, 100)!
	fake.nanos = 5
	timer.poll() or {
		assert err.msg().contains('moved backwards')
		return
	}
	assert false
}

fn test_version_embedding() {
	assert app_version == '0.1.0'
	assert collection_version.len > 0
}
