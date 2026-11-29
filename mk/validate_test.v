module main

import os

fn test_semver_accepts_stable_versions() {
	assert valid_semver('0.1.0')
	assert valid_semver('1.20.300')
	assert !valid_semver('1.2')
	assert !valid_semver('01.2.3')
	assert !valid_semver('1.2.3-dev')
	assert !valid_semver('1.2.3+host')
}

fn test_collection_version_keeps_project_format() {
	assert valid_collection_version('26.1.6304.0.1-dev')
	assert valid_collection_version('26.1.6304.0.1')
	assert !valid_collection_version('0.1.0')
	assert !valid_collection_version('26.1.999.0.1-dev')
}

fn registry_error(root string) string {
	app_names(root) or { return err.msg() }
	return ''
}

fn test_registry_rejects_duplicate_and_invalid_slugs() {
	root := os.join_path(os.temp_dir(), 'spotlight-apps-registry-${os.getpid()}')
	os.mkdir_all(os.join_path(root, 'mk')) or { panic(err) }
	defer {
		os.rmdir_all(root) or {}
	}
	registry_path := os.join_path(root, 'mk', 'apps.txt')
	os.write_file(registry_path, 'findit\nfindit\n') or { panic(err) }
	assert registry_error(root).contains('duplicate')
	os.write_file(registry_path, 'Findit\n') or { panic(err) }
	assert registry_error(root).contains('invalid app slug')
}

fn test_contract_validator_checks_identity_and_sections() {
	path := os.join_path(os.temp_dir(), 'spotlight-apps-contract-${os.getpid()}.md')
	os.write_file(path, '---
id: fixture
name: Fixture
kind: utility
status: partial
entry: fixture.exe
source: src/
license: GPL-2.0-or-later
delivery: native
upstream: null
---

# Fixture

Fixture is a test contract.

## Purpose

Test validation.

## Non-goals

No shell.

## Dependencies

None.

## First acceptance test

Run the fixture tests.
') or {
		panic(err)
	}
	defer {
		os.rm(path) or {}
	}
	contract := validate_contract(path, 'fixture') or { panic(err) }
	assert contract.id == 'fixture'
	assert contract.status == 'partial'
	assert contract.body.contains('Run the fixture tests.')
}
