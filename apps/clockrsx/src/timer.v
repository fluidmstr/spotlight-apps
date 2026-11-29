// SPDX-License-Identifier: GPL-2.0-or-later
module main

import time

// MonotonicClock is the only time source used by timers.
pub interface MonotonicClock {
	now_nanos() u64
}

// SystemMonotonicClock reads the host monotonic counter when explicitly constructed.
pub struct SystemMonotonicClock {}

// now_nanos returns the host monotonic time in nanoseconds.
pub fn (clock SystemMonotonicClock) now_nanos() u64 {
	return time.sys_mono_now()
}

// TimerState includes idle plus the running/completed/cancelled lifecycle.
pub enum TimerState {
	idle
	running
	completed
	cancelled
}

// TimerEvent is emitted only on the first completed poll.
pub enum TimerEvent {
	none
	completed
}

// TimerObservation is a UI-neutral timer snapshot.
pub struct TimerObservation {
pub:
	state        TimerState
	event        TimerEvent
	remaining_ns u64
}

// Timer owns one deadline and never writes system time.
pub struct Timer {
mut:
	clock            MonotonicClock
	state            TimerState
	started_ns       u64
	deadline_ns      u64
	last_ns          u64
	completion_count int
}

// start_timer validates a duration and creates a running timer.
pub fn start_timer(clock MonotonicClock, duration_ns u64) !Timer {
	if duration_ns == 0 {
		return error('timer duration must be greater than zero')
	}
	if duration_ns > max_duration_ns {
		return error('timer duration is too large')
	}
	now := clock.now_nanos()
	if duration_ns > ~u64(0) - now {
		return error('timer deadline overflows the monotonic clock')
	}
	return Timer{
		clock:       clock
		state:       .running
		started_ns:  now
		deadline_ns: now + duration_ns
		last_ns:     now
	}
}

fn (mut timer Timer) checked_now() !u64 {
	now := timer.clock.now_nanos()
	if now < timer.last_ns {
		return error('monotonic clock moved backwards')
	}
	timer.last_ns = now
	return now
}

// poll delivers completion exactly once at or after the deadline.
pub fn (mut timer Timer) poll() !TimerObservation {
	now := timer.checked_now()!
	mut event := TimerEvent.none
	if timer.state == .running && now >= timer.deadline_ns {
		timer.state = .completed
		timer.completion_count++
		event = .completed
	}
	remaining := if timer.state == .running { timer.deadline_ns - now } else { u64(0) }
	return TimerObservation{
		state:        timer.state
		event:        event
		remaining_ns: remaining
	}
}

// cancel stops a running timer before completion.
pub fn (mut timer Timer) cancel() ! {
	if timer.state != .running {
		return error('only a running timer can be cancelled')
	}
	timer.state = .cancelled
}

// completion_count returns the number of delivered completion events.
pub fn (timer &Timer) completion_count() int {
	return timer.completion_count
}

// current_state returns the lifecycle state without advancing the deadline.
pub fn (timer &Timer) current_state() TimerState {
	return timer.state
}
