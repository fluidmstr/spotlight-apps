module core

import json
import os
import strings

pub const max_snapshot_bytes = 1024 * 1024
pub const max_services = 4096

// ServiceSnapshot records an explicit observed service state.
pub struct ServiceSnapshot {
pub:
	name  string
	state string
}

// SystemSnapshot is the JSON input contract for the system-information viewer.
pub struct SystemSnapshot {
pub:
	product_version    string
	collection_version string
	app_version        string
	abi                ?string
	mode               ?string
	nt_commit          ?string
	pe_commit          ?string
	display_width      ?int
	display_height     ?int
	pixel_format       ?string
	keyboard_ready     ?bool
	mouse_ready        ?bool
	services           ?[]ServiceSnapshot
}

fn version_value(value string) string {
	return if value.trim_space() == '' { 'Unavailable' } else { value }
}

fn optional_text(value ?string) string {
	if value == none {
		return 'Unavailable'
	}
	return if value.trim_space() == '' { 'Unavailable' } else { value }
}

fn valid_label(value string, maximum int) bool {
	if value.len > maximum {
		return false
	}
	for character in value {
		if character < 0x20 || character == 0x7f {
			return false
		}
	}
	return true
}

fn valid_pixel_format(value string) bool {
	return match value {
		'rgb332', 'rgb444', 'rgb555', 'rgb565', 'bgr555', 'bgr565', 'rgb888', 'bgr888', 'xrgb8888',
		'xbgr8888', 'argb8888', 'abgr8888' {
			true
		}
		else {
			false
		}
	}
}

fn valid_service_state(value string) bool {
	return match value {
		'running', 'stopped', 'starting', 'stopping', 'paused', 'unavailable' { true }
		else { false }
	}
}

// validate_snapshot rejects malformed dimensions, formats, identities, and service states.
pub fn validate_snapshot(snapshot SystemSnapshot) ! {
	for value in [snapshot.product_version, snapshot.collection_version, snapshot.app_version] {
		if value != '' && !valid_label(value, 128) {
			return error('version metadata contains invalid text')
		}
	}
	if (snapshot.display_width == none && snapshot.display_height != none)
		|| (snapshot.display_width != none && snapshot.display_height == none) {
		return error('display_width and display_height must be supplied together')
	}
	if width := snapshot.display_width {
		height := snapshot.display_height or { return error('display_height is missing') }
		if width <= 0 || height <= 0 || width > 32768 || height > 32768 {
			return error('display dimensions must be in 1..32768')
		}
	}
	if format := snapshot.pixel_format {
		if format != '' && !valid_pixel_format(format) {
			return error('unsupported pixel format: ${format}')
		}
	}
	for value in [snapshot.abi, snapshot.mode, snapshot.nt_commit, snapshot.pe_commit] {
		if value != none {
			if value != '' && !valid_label(value, 128) {
				return error('optional metadata contains invalid text')
			}
		}
	}
	if services := snapshot.services {
		if services.len > max_services {
			return error('snapshot exceeds ${max_services} services')
		}
		for service in services {
			if service.name.trim_space() == '' || service.name.len > 256
				|| !valid_label(service.name, 256) {
				return error('service name is invalid')
			}
			if !valid_service_state(service.state) {
				return error('service ${service.name} has an invalid or missing state')
			}
		}
	}
}

// decode_snapshot parses and validates one JSON snapshot.
pub fn decode_snapshot(text string) !SystemSnapshot {
	snapshot := json.decode(SystemSnapshot, text)!
	validate_snapshot(snapshot)!
	return snapshot
}

// read_snapshot loads a size-bounded JSON snapshot from disk.
pub fn read_snapshot(path string) !SystemSnapshot {
	if !os.exists(path) || os.is_dir(path) {
		return error('snapshot file is unavailable: ${path}')
	}
	if os.file_size(path) > max_snapshot_bytes {
		return error('snapshot exceeds ${max_snapshot_bytes} bytes')
	}
	return decode_snapshot(os.read_file(path)!)
}

// unavailable_snapshot supplies embedded versions without inventing platform state.
pub fn unavailable_snapshot(product_version string, collection_version string, app_version string) SystemSnapshot {
	return SystemSnapshot{
		product_version:    product_version
		collection_version: collection_version
		app_version:        app_version
	}
}

fn sorted_services(snapshot SystemSnapshot) []ServiceSnapshot {
	if snapshot.services == none {
		return []ServiceSnapshot{}
	}
	mut services := (snapshot.services or { []ServiceSnapshot{} }).clone()
	services.sort_with_compare(fn (left &ServiceSnapshot, right &ServiceSnapshot) int {
		if left.name < right.name {
			return -1
		}
		if left.name > right.name {
			return 1
		}
		if left.state < right.state {
			return -1
		}
		if left.state > right.state {
			return 1
		}
		return 0
	})
	return services
}

fn readiness(value ?bool) string {
	if value == none {
		return 'Unavailable'
	}
	return if value { 'Ready' } else { 'Not ready' }
}

fn display_value(snapshot SystemSnapshot) string {
	if snapshot.display_width == none || snapshot.display_height == none {
		return 'Unavailable'
	}
	width := snapshot.display_width or { return 'Unavailable' }
	height := snapshot.display_height or { return 'Unavailable' }
	return '${width}x${height}, pixel format: ${optional_text(snapshot.pixel_format)}'
}

// render_text renders stable human-readable system information.
pub fn render_text(snapshot SystemSnapshot) string {
	mut output := strings.new_builder(1024)
	output.write_string('Product version: ${version_value(snapshot.product_version)}\n')
	output.write_string('Collection version: ${version_value(snapshot.collection_version)}\n')
	output.write_string('App version: ${version_value(snapshot.app_version)}\n')
	output.write_string('ABI: ${optional_text(snapshot.abi)}\n')
	output.write_string('Mode: ${optional_text(snapshot.mode)}\n')
	output.write_string('NT commit: ${optional_text(snapshot.nt_commit)}\n')
	output.write_string('PE commit: ${optional_text(snapshot.pe_commit)}\n')
	output.write_string('Display: ${display_value(snapshot)}\n')
	output.write_string('Keyboard: ${readiness(snapshot.keyboard_ready)}\n')
	output.write_string('Mouse: ${readiness(snapshot.mouse_ready)}\n')
	if snapshot.services == none {
		output.write_string('Services: Unavailable\n')
	} else {
		services := sorted_services(snapshot)
		output.write_string('Services: ${services.len}\n')
		for service in services {
			output.write_string('- ${json.encode(service.name)}: ${service.state}\n')
		}
	}
	return output.str()
}

fn json_optional_int(value ?int) string {
	if value == none {
		return json.encode('Unavailable')
	}
	return '${value}'
}

fn json_optional_bool(value ?bool) string {
	if value == none {
		return json.encode('Unavailable')
	}
	return if value { 'true' } else { 'false' }
}

// render_json emits deterministic JSON with explicit Unavailable sentinels.
pub fn render_json(snapshot SystemSnapshot) string {
	mut output := strings.new_builder(1024)
	output.write_string('{"product_version":${json.encode(version_value(snapshot.product_version))},')
	output.write_string('"collection_version":${json.encode(version_value(snapshot.collection_version))},')
	output.write_string('"app_version":${json.encode(version_value(snapshot.app_version))},')
	output.write_string('"abi":${json.encode(optional_text(snapshot.abi))},')
	output.write_string('"mode":${json.encode(optional_text(snapshot.mode))},')
	output.write_string('"nt_commit":${json.encode(optional_text(snapshot.nt_commit))},')
	output.write_string('"pe_commit":${json.encode(optional_text(snapshot.pe_commit))},')
	output.write_string('"display_width":${json_optional_int(snapshot.display_width)},')
	output.write_string('"display_height":${json_optional_int(snapshot.display_height)},')
	output.write_string('"pixel_format":${json.encode(optional_text(snapshot.pixel_format))},')
	output.write_string('"keyboard_ready":${json_optional_bool(snapshot.keyboard_ready)},')
	output.write_string('"mouse_ready":${json_optional_bool(snapshot.mouse_ready)},')
	if snapshot.services == none {
		output.write_string('"services":"Unavailable"}')
	} else {
		services := sorted_services(snapshot)
		output.write_string('"services":[')
		for index, service in services {
			if index > 0 {
				output.write_string(',')
			}
			output.write_string('{"name":${json.encode(service.name)},"state":${json.encode(service.state)}}')
		}
		output.write_string(']}')
	}
	return output.str()
}
