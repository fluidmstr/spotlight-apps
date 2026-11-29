module core

fn expect_snapshot_error(text string) {
	decode_snapshot(text) or {
		assert err.msg() != ''
		return
	}
	assert false
}

fn test_valid_snapshot_rendering() {
	snapshot := decode_snapshot('{
		"product_version":"10.0.19045.1-dev",
		"collection_version":"26.1.4280.0.1-dev",
		"app_version":"0.1.0",
		"abi":"windows-x64-19045",
		"mode":"pe-proof",
		"nt_commit":"84bd91e7",
		"pe_commit":"cdd5780a",
		"display_width":1280,
		"display_height":800,
		"pixel_format":"bgr888",
		"keyboard_ready":true,
		"mouse_ready":false,
		"services":[{"name":"video","state":"running"},{"name":"input","state":"stopped"}]
	}') or {
		panic(err)
	}
	text := render_text(snapshot)
	assert text.contains('Display: 1280x800, pixel format: bgr888')
	assert text.contains('Keyboard: Ready')
	assert text.contains('Mouse: Not ready')
	input_index := text.index('"input"') or { -1 }
	video_index := text.index('"video"') or { -1 }
	assert input_index >= 0
	assert video_index > input_index
	json_text := render_json(snapshot)
	assert json_text.contains('"display_width":1280')
	assert json_text.contains('"mouse_ready":false')
	json_input := json_text.index('"name":"input"') or { -1 }
	json_video := json_text.index('"name":"video"') or { -1 }
	assert json_input >= 0
	assert json_video > json_input
}

fn test_missing_optional_fields_are_unavailable() {
	snapshot := decode_snapshot('{
		"product_version":"product",
		"collection_version":"collection",
		"app_version":"0.1.0"
	}') or {
		panic(err)
	}
	text := render_text(snapshot)
	assert text.contains('ABI: Unavailable')
	assert text.contains('NT commit: Unavailable')
	assert text.contains('PE commit: Unavailable')
	assert text.contains('Display: Unavailable')
	assert text.contains('Keyboard: Unavailable')
	assert text.contains('Mouse: Unavailable')
	assert text.contains('Services: Unavailable')
	json_text := render_json(snapshot)
	assert json_text.contains('"display_width":"Unavailable"')
	assert json_text.contains('"keyboard_ready":"Unavailable"')
	assert json_text.contains('"services":"Unavailable"')
	assert !json_text.contains('"display_width":0')
}

fn test_empty_service_list_is_not_unavailable() {
	snapshot := decode_snapshot('{"services":[]}') or { panic(err) }
	assert render_text(snapshot).contains('Services: 0')
	assert render_json(snapshot).contains('"services":[]')
}

fn test_malformed_and_invalid_snapshots_fail() {
	expect_snapshot_error('{')
	expect_snapshot_error('{"display_width":0,"display_height":800,"pixel_format":"bgr888"}')
	expect_snapshot_error('{"display_width":-1,"display_height":800,"pixel_format":"bgr888"}')
	expect_snapshot_error('{"display_width":32769,"display_height":800,"pixel_format":"bgr888"}')
	expect_snapshot_error('{"display_width":1280,"pixel_format":"bgr888"}')
	expect_snapshot_error('{"display_width":1280,"display_height":800,"pixel_format":"made-up"}')
	expect_snapshot_error('{"services":[{"name":"video"}]}')
	expect_snapshot_error('{"services":[{"name":"","state":"running"}]}')
}

fn test_unavailable_snapshot_keeps_known_versions() {
	snapshot := unavailable_snapshot('26.1.4280.0.1-dev', '26.1.4280.0.1-dev', '0.1.0')
	text := render_text(snapshot)
	assert text.contains('Product version: 26.1.4280.0.1-dev')
	assert text.contains('App version: 0.1.0')
	assert text.contains('Mode: Unavailable')
	assert text.contains('Services: Unavailable')
}
