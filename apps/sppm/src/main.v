// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

import os

const usage = 'Spotlight Partition Manager ${app_version} (host file images only)

Usage:
  sppm inspect IMAGE
  sppm plan --image IMAGE --esp-mib N --system-mib N --recovery-mib N
  sppm apply --image IMAGE --plan PLAN.json [--confirm DIGEST]
  sppm --help
  sppm --version

inspect and plan are read-only. apply replaces only the protective MBR and GPT metadata
of a regular file image, after an exact digest confirmation, journal, and backup.
No filesystem formatting, payload copy, bootloader, or Secure Boot support is provided.

Exit codes: 0 success, 1 runtime failure or cancellation, 2 usage error.'

enum CommandKind {
	help
	version
	inspect
	plan
	apply
}

struct CliCommand {
	kind    CommandKind
	image   string
	plan    string
	confirm string
	request PlanRequest
}

struct UsageError {
	message string
}

fn (error UsageError) msg() string {
	return error.message
}

fn (error UsageError) code() int {
	return 2
}

fn usage_error(message string) UsageError {
	return UsageError{
		message: message
	}
}

fn parse_cli(args []string) !CliCommand {
	if args.len == 0 {
		return usage_error('a command is required')
	}
	if args[0] in ['--help', '-h'] {
		if args.len != 1 {
			return usage_error('--help does not accept other arguments')
		}
		return CliCommand{
			kind: .help
		}
	}
	if args[0] == '--version' {
		if args.len != 1 {
			return usage_error('--version does not accept other arguments')
		}
		return CliCommand{
			kind: .version
		}
	}
	command := args[0]
	if command !in ['inspect', 'plan', 'apply'] {
		return usage_error('unknown command: ${command}')
	}
	if args.len == 2 && args[1] in ['--help', '-h'] {
		return CliCommand{
			kind: .help
		}
	}
	match command {
		'inspect' {
			if args.len != 2 {
				return usage_error('inspect requires exactly one IMAGE')
			}
			return CliCommand{
				kind:  .inspect
				image: args[1]
			}
		}
		'plan', 'apply' {
			mut values := map[string]string{}
			mut index := 1
			for index < args.len {
				option := args[index]
				if option !in ['--image', '--esp-mib', '--system-mib', '--recovery-mib', '--plan',
					'--confirm'] {
					return usage_error('unknown ${command} option: ${option}')
				}
				allowed := if command == 'plan' {
					option in ['--image', '--esp-mib', '--system-mib', '--recovery-mib']
				} else {
					option in ['--image', '--plan', '--confirm']
				}
				if !allowed {
					return usage_error('${option} is not valid for ${command}')
				}
				if values[option].len > 0 {
					return usage_error('duplicate option: ${option}')
				}
				if index + 1 >= args.len {
					return usage_error('${option} requires a value')
				}
				values[option] = args[index + 1]
				index += 2
			}
			if values['--image'].len == 0 {
				return usage_error('${command} requires --image IMAGE')
			}
			if command == 'plan' {
				if values['--esp-mib'].len == 0 || values['--system-mib'].len == 0
					|| values['--recovery-mib'].len == 0 {
					return usage_error('plan requires --esp-mib, --system-mib, and --recovery-mib')
				}
				return CliCommand{
					kind:    .plan
					image:   values['--image']
					request: PlanRequest{
						esp_mib:      parse_mib(values['--esp-mib'], '--esp-mib')!
						system_mib:   parse_mib(values['--system-mib'], '--system-mib')!
						recovery_mib: parse_mib(values['--recovery-mib'], '--recovery-mib')!
					}
				}
			}
			if values['--plan'].len == 0 {
				return usage_error('apply requires --plan PLAN.json')
			}
			return CliCommand{
				kind:    .apply
				image:   values['--image']
				plan:    values['--plan']
				confirm: values['--confirm']
			}
		}
		else {
			return usage_error('unsupported command')
		}
	}
}

fn format_inspection(layout DiskLayout) string {
	mut output := 'Image size: ${layout.image_size} bytes\n'
	output += 'Sector size: ${sector_size} bytes\n'
	output += 'Total LBAs: ${layout.total_lbas}\n'
	output += 'Scheme: ${layout.scheme.to_upper()}\n'
	if layout.scheme == 'gpt' {
		output += 'Disk GUID: ${layout.header.disk_guid}\n'
		output += 'Usable LBAs: ${layout.header.first_usable}..${layout.header.last_usable}\n'
		output += 'Partition entries: ${layout.header.entry_count} x ${layout.header.entry_size} bytes\n'
		output += 'Primary header CRC32: valid\n'
		output += 'Primary array CRC32: valid\n'
		output += 'Backup header CRC32: valid\n'
		output += 'Backup array CRC32: valid\n'
		output += 'Metadata SHA-256: ${layout.metadata_sha256}\n'
		for partition in layout.partitions {
			output += 'Partition ${partition.index}:\n'
			output += '  Type GUID: ${partition.type_guid}\n'
			output += '  Unique GUID: ${partition.unique_guid}\n'
			output += '  Start LBA: ${partition.start_lba}\n'
			output += '  End LBA: ${partition.end_lba}\n'
			output += '  Name: ${partition.name}\n'
			output += '  Attributes: 0x${partition.attributes:016x}\n'
		}
	} else {
		output += 'GPT header CRC32: Unavailable\n'
		output += 'GPT array CRC32: Unavailable\n'
		for partition in layout.mbr_partitions {
			output += 'MBR partition ${partition.index}:\n'
			output += '  Type: 0x${partition.type_code:02x}\n'
			output += '  Bootable: ${partition.boot}\n'
			output += '  Start LBA: ${partition.start_lba}\n'
			output += '  Sectors: ${partition.sectors}\n'
		}
	}
	return output
}

fn print_apply_scope(image string, digest string) {
	eprintln('DESTRUCTIVE PARTITION-TABLE REPLACEMENT')
	eprintln('Image: ${image}')
	eprintln('Scope: protective MBR plus primary and backup GPT headers and arrays only.')
	eprintln('Existing GPT entries are preserved; partition payload bytes are not written or copied.')
	eprintln('No FAT/NTFS formatting, payload copy, boot entry, bootloader, or Secure Boot writes.')
	eprintln('Journal: ${journal_path(image)}')
	eprintln('Backup: ${backup_path(image)}')
	eprintln('Required literal confirmation: --confirm ${digest}')
	eprintln('Without that exact digest, apply is cancelled and the image is not modified.')
}

fn run(args []string) int {
	command := parse_cli(args) or {
		if err is UsageError {
			eprintln('sppm: ${err.msg()}')
			eprintln('Run sppm --help for usage.')
			return 2
		}
		eprintln('sppm: ${err.msg()}')
		return 2
	}
	match command.kind {
		.help {
			println(usage)
			return 0
		}
		.version {
			println('sppm ${app_version} (Spotlight Apps ${collection_version})')
			return 0
		}
		.inspect {
			mut handle := open_existing_file(command.image, false) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			defer {
				handle.close()
			}
			layout := parse_disk(mut handle) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			print('Image: ${command.image}\n${format_inspection(layout)}')
			return 0
		}
		.plan {
			mut handle := open_existing_file(command.image, false) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			defer {
				handle.close()
			}
			layout := parse_disk(mut handle) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			plan := create_plan(layout, command.request) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			print(plan_json(plan))
			return 0
		}
		.apply {
			plan := read_plan(command.plan) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			print_apply_scope(command.image, plan.digest)
			result := apply_plan(command.image, command.plan, command.confirm) or {
				eprintln('sppm: ${err.msg()}')
				return 1
			}
			println('Applied and verified partition metadata.')
			println('Metadata SHA-256: ${result.metadata_sha256}')
			println('Journal: ${result.journal_path}')
			println('Backup: ${result.backup_path}')
			return 0
		}
	}
}

fn main() {
	exit(run(os.args[1..]))
}
