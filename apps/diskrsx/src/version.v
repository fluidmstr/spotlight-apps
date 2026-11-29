// Copyright (C) 2026 Spotlight contributors
// This program is free software under the GNU General Public License version 2 or later.
// See ../../../LICENSE for the complete license and warranty disclaimer.

module main

const app_version = $embed_file('@DIR/../VERSION').to_string().trim_space()

const collection_version = $embed_file('@DIR/../../../VERSION').to_string().trim_space()
