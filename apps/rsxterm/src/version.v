module main

const version = $embed_file('@DIR/../VERSION').to_string().trim_space()
const collection_version = $embed_file('@DIR/../../../VERSION').to_string().trim_space()
