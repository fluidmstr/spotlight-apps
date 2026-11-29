module core

fn expect_snapshot_error(text string) {
	decode_snapshot(text) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn fixture_snapshot() TaskSnapshot {
	return decode_snapshot('{
		"processes":[
			{"pid":20,"name":"Worker","state":"waiting","working_set_bytes":2048},
			{"pid":3,"name":"System","state":"running","virtual_bytes":4096,"cpu_percent":0,"thread_count":1}
		],
		"threads":[
			{"tid":102,"pid":20,"name":"Worker thread","state":"waiting"},
			{"tid":9,"pid":3,"name":"Main","state":"running","cpu_time_ticks":0},
			{"tid":101,"pid":20,"name":"Worker main","state":"suspended","cpu_time_ticks":42}
		]
	}') or {
		panic(err)
	}
}

fn test_ordering_and_filtering() {
	snapshot := fixture_snapshot()
	selected := filter_snapshot(snapshot, none) or { panic(err) }
	assert selected.processes.len == 2
	assert selected.processes[0].pid == 3
	assert selected.processes[1].pid == 20
	assert selected.threads.len == 3
	assert selected.threads[0].tid == 9
	assert selected.threads[1].tid == 101
	assert selected.threads[2].tid == 102
	filtered := filter_snapshot(snapshot, u64(20)) or { panic(err) }
	assert filtered.processes.len == 1
	assert filtered.processes[0].pid == 20
	assert filtered.threads.len == 2
	assert filtered.threads[0].tid == 101
	assert filtered.threads[1].tid == 102
}

fn test_missing_metrics_are_unavailable_and_zero_is_preserved() {
	selected := filter_snapshot(fixture_snapshot(), none) or { panic(err) }
	text := render_text(selected)
	assert text.contains('"Worker"\twaiting\t2048\tUnavailable\tUnavailable\tUnavailable')
	assert text.contains('"System"\trunning\tUnavailable\t4096\t0.00\t1')
	assert text.contains('102\t20\t"Worker thread"\twaiting\tUnavailable')
	assert text.contains('9\t3\t"Main"\trunning\t0')
	json_text := render_json(selected)
	assert json_text.contains('"working_set_bytes":"Unavailable"')
	assert json_text.contains('"cpu_percent":0.00')
	assert json_text.contains('"cpu_time_ticks":0')
	assert !json_text.contains('"working_set_bytes":0')
}

fn test_duplicate_and_invalid_ids_are_rejected() {
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A","state":"running"},{"pid":1,"name":"B","state":"running"}]}')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A","state":"running"}],"threads":[{"tid":2,"pid":1,"name":"T","state":"running"},{"tid":2,"pid":1,"name":"U","state":"running"}]}')
	expect_snapshot_error('{"processes":[{"pid":0,"name":"A","state":"running"}]}')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A","state":"running"}],"threads":[{"tid":0,"pid":1,"name":"T","state":"running"}]}')
	expect_snapshot_error('{"processes":[{"pid":-1,"name":"A","state":"running"}]}')
}

fn test_malformed_orphan_and_invalid_metrics_are_rejected() {
	expect_snapshot_error('{')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A","state":"running"}],"threads":[{"tid":2,"pid":9,"name":"T","state":"running"}]}')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A","state":"running","cpu_percent":-0.5}]}')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"A"}]}')
	expect_snapshot_error('{"processes":[{"pid":1,"name":"","state":"running"}]}')
}

fn test_unknown_process_filter_fails() {
	filter_snapshot(fixture_snapshot(), u64(999)) or {
		assert err.msg().contains('process not found')
		return
	}
	assert false
}
