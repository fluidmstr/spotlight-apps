module core

import json
import math
import os
import strings

pub const max_snapshot_bytes = 4 * 1024 * 1024
pub const max_entries = 10000

// ProcessSnapshot records stable process identity and optional observed metrics.
pub struct ProcessSnapshot {
pub:
	pid               u64
	name              string
	state             string
	working_set_bytes ?u64
	virtual_bytes     ?u64
	cpu_percent       ?f64
	thread_count      ?u64
}

// ThreadSnapshot records stable thread identity and an optional timing metric.
pub struct ThreadSnapshot {
pub:
	tid            u64
	pid            u64
	name           string
	state          string
	cpu_time_ticks ?u64
}

// TaskSnapshot is the JSON input contract for the read-only viewer.
pub struct TaskSnapshot {
pub:
	processes []ProcessSnapshot
	threads   []ThreadSnapshot
}

fn valid_name(value string) bool {
	if value.trim_space() == '' || value.len > 256 {
		return false
	}
	for character in value {
		if character < 0x20 || character == 0x7f {
			return false
		}
	}
	return true
}

fn valid_state(value string) bool {
	return match value {
		'running', 'waiting', 'suspended', 'terminated', 'unavailable' { true }
		else { false }
	}
}

// validate_snapshot rejects invalid or duplicate IDs, orphan threads, and bad metrics.
pub fn validate_snapshot(snapshot TaskSnapshot) ! {
	if snapshot.processes.len > max_entries || snapshot.threads.len > max_entries {
		return error('snapshot exceeds ${max_entries} processes or threads')
	}
	mut process_ids := map[u64]bool{}
	for process in snapshot.processes {
		if process.pid == 0 {
			return error('process ID must be positive')
		}
		if process.pid in process_ids {
			return error('duplicate process ID: ${process.pid}')
		}
		process_ids[process.pid] = true
		if !valid_name(process.name) {
			return error('process ${process.pid} has an invalid name')
		}
		if !valid_state(process.state) {
			return error('process ${process.pid} has an invalid or missing state')
		}
		if percent := process.cpu_percent {
			if percent < 0 || math.is_nan(percent) || math.is_inf(percent, 0) {
				return error('process ${process.pid} has an invalid CPU metric')
			}
		}
	}
	mut thread_ids := map[u64]bool{}
	for thread_entry in snapshot.threads {
		if thread_entry.tid == 0 || thread_entry.pid == 0 {
			return error('thread and process IDs must be positive')
		}
		if thread_entry.tid in thread_ids {
			return error('duplicate thread ID: ${thread_entry.tid}')
		}
		thread_ids[thread_entry.tid] = true
		if thread_entry.pid !in process_ids {
			return error('thread ${thread_entry.tid} refers to unknown process ${thread_entry.pid}')
		}
		if !valid_name(thread_entry.name) {
			return error('thread ${thread_entry.tid} has an invalid name')
		}
		if !valid_state(thread_entry.state) {
			return error('thread ${thread_entry.tid} has an invalid or missing state')
		}
	}
}

// decode_snapshot parses and validates one JSON process/thread snapshot.
pub fn decode_snapshot(text string) !TaskSnapshot {
	snapshot := json.decode(TaskSnapshot, text)!
	validate_snapshot(snapshot)!
	return snapshot
}

// read_snapshot loads a size-bounded JSON snapshot from disk.
pub fn read_snapshot(path string) !TaskSnapshot {
	if !os.exists(path) || os.is_dir(path) {
		return error('snapshot file is unavailable: ${path}')
	}
	if os.file_size(path) > max_snapshot_bytes {
		return error('snapshot exceeds ${max_snapshot_bytes} bytes')
	}
	return decode_snapshot(os.read_file(path)!)
}

fn matches_process(pid u64, process_id ?u64) bool {
	if process_id == none {
		return true
	}
	return pid == process_id
}

fn sorted_processes(snapshot TaskSnapshot, process_id ?u64) ![]ProcessSnapshot {
	mut processes := []ProcessSnapshot{}
	for process in snapshot.processes {
		if matches_process(process.pid, process_id) {
			processes << process
		}
	}
	if process_id != none && processes.len == 0 {
		wanted := process_id
		return error('process not found: ${wanted}')
	}
	processes.sort_with_compare(fn (left &ProcessSnapshot, right &ProcessSnapshot) int {
		if left.pid < right.pid {
			return -1
		}
		if left.pid > right.pid {
			return 1
		}
		if left.name < right.name {
			return -1
		}
		if left.name > right.name {
			return 1
		}
		return 0
	})
	return processes
}

fn sorted_threads(snapshot TaskSnapshot, process_id ?u64) []ThreadSnapshot {
	mut threads := []ThreadSnapshot{}
	for thread_entry in snapshot.threads {
		if matches_process(thread_entry.pid, process_id) {
			threads << thread_entry
		}
	}
	threads.sort_with_compare(fn (left &ThreadSnapshot, right &ThreadSnapshot) int {
		if left.pid < right.pid {
			return -1
		}
		if left.pid > right.pid {
			return 1
		}
		if left.tid < right.tid {
			return -1
		}
		if left.tid > right.tid {
			return 1
		}
		if left.name < right.name {
			return -1
		}
		if left.name > right.name {
			return 1
		}
		return 0
	})
	return threads
}

// filter_snapshot selects one process and its threads without changing the source.
pub fn filter_snapshot(snapshot TaskSnapshot, process_id ?u64) !TaskSnapshot {
	processes := sorted_processes(snapshot, process_id)!
	threads := sorted_threads(snapshot, process_id)
	return TaskSnapshot{
		processes: processes
		threads:   threads
	}
}

fn u64_metric(value ?u64) string {
	number := value or { return 'Unavailable' }
	return '${number}'
}

fn cpu_metric(value ?f64) string {
	number := value or { return 'Unavailable' }
	return '${number:.2f}'
}

// render_text renders deterministic tab-separated process and thread tables.
pub fn render_text(snapshot TaskSnapshot) string {
	mut output := strings.new_builder(1024)
	output.write_string('Processes: ${snapshot.processes.len}\n')
	output.write_string('PID\tNAME\tSTATE\tWORKING_SET_BYTES\tVIRTUAL_BYTES\tCPU_PERCENT\tTHREAD_COUNT\n')
	for process in snapshot.processes {
		output.write_string('${process.pid}\t${json.encode(process.name)}\t${process.state}\t')
		output.write_string('${u64_metric(process.working_set_bytes)}\t')
		output.write_string('${u64_metric(process.virtual_bytes)}\t')
		output.write_string('${cpu_metric(process.cpu_percent)}\t')
		output.write_string('${u64_metric(process.thread_count)}\n')
	}
	output.write_string('Threads: ${snapshot.threads.len}\n')
	output.write_string('TID\tPID\tNAME\tSTATE\tCPU_TIME_TICKS\n')
	for thread_entry in snapshot.threads {
		output.write_string('${thread_entry.tid}\t${thread_entry.pid}\t${json.encode(thread_entry.name)}\t${thread_entry.state}\t')
		output.write_string('${u64_metric(thread_entry.cpu_time_ticks)}\n')
	}
	return output.str()
}

fn json_u64_metric(value ?u64) string {
	number := value or { return json.encode('Unavailable') }
	return '${number}'
}

fn json_cpu_metric(value ?f64) string {
	number := value or { return json.encode('Unavailable') }
	return '${number:.2f}'
}

// render_json emits deterministic JSON with explicit Unavailable metric sentinels.
pub fn render_json(snapshot TaskSnapshot) string {
	mut output := strings.new_builder(1024)
	output.write_string('{"processes":[')
	for index, process in snapshot.processes {
		if index > 0 {
			output.write_string(',')
		}
		output.write_string('{"pid":${process.pid},"name":${json.encode(process.name)},')
		output.write_string('"state":${json.encode(process.state)},')
		output.write_string('"working_set_bytes":${json_u64_metric(process.working_set_bytes)},')
		output.write_string('"virtual_bytes":${json_u64_metric(process.virtual_bytes)},')
		output.write_string('"cpu_percent":${json_cpu_metric(process.cpu_percent)},')
		output.write_string('"thread_count":${json_u64_metric(process.thread_count)}}')
	}
	output.write_string('],"threads":[')
	for index, thread_entry in snapshot.threads {
		if index > 0 {
			output.write_string(',')
		}
		output.write_string('{"tid":${thread_entry.tid},"pid":${thread_entry.pid},')
		output.write_string('"name":${json.encode(thread_entry.name)},"state":${json.encode(thread_entry.state)},')
		output.write_string('"cpu_time_ticks":${json_u64_metric(thread_entry.cpu_time_ticks)}}')
	}
	output.write_string(']}')
	return output.str()
}
