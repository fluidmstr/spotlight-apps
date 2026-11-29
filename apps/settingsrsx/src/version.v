// SPDX-License-Identifier: GPL-2.0-or-later
module main

const version = $embed_file('@DIR/../VERSION').to_string().trim_space()
const collection_version = $embed_file('@DIR/../../../VERSION').to_string().trim_space()
const app_version = version
