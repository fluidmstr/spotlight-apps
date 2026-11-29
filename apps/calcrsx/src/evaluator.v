// SPDX-License-Identifier: GPL-2.0-or-later
module main

import math
import strconv

const max_expression_bytes = 4096
const max_nesting_depth = 64

// Locale selects the one accepted decimal separator.
pub enum Locale {
	en
	ru
}

// CalcErrorKind is a stable machine-readable evaluation failure category.
pub enum CalcErrorKind {
	none
	invalid_expression
	divide_by_zero
	non_finite
}

// Calculation is the complete outcome of one expression evaluation.
pub struct Calculation {
pub:
	value         f64
	error_kind    CalcErrorKind
	error_message string
	position      int
}

// ok reports whether evaluation produced a finite result.
pub fn (result Calculation) ok() bool {
	return result.error_kind == .none
}

// error_code returns a deterministic identifier for scripts.
pub fn (result Calculation) error_code() string {
	return match result.error_kind {
		.none { '' }
		.invalid_expression { 'invalid-expression' }
		.divide_by_zero { 'divide-by-zero' }
		.non_finite { 'non-finite' }
	}
}

// error_text includes a one-based position when one is available.
pub fn (result Calculation) error_text() string {
	if result.position > 0 {
		return '${result.error_message} at position ${result.position}'
	}
	return result.error_message
}

// parse_locale parses the supported locale identifiers.
pub fn parse_locale(value string) !Locale {
	return match value.trim_space().to_lower() {
		'en' { Locale.en }
		'ru' { Locale.ru }
		else { error('locale must be en or ru') }
	}
}

struct Parser {
	input  string
	locale Locale
mut:
	pos            int
	error_kind     CalcErrorKind
	error_message  string
	error_position int
}

fn (mut parser Parser) fail(kind CalcErrorKind, message string, position int) f64 {
	if parser.error_kind == .none {
		parser.error_kind = kind
		parser.error_message = message
		parser.error_position = position
	}
	return 0.0
}

fn (mut parser Parser) skip_space() {
	for parser.pos < parser.input.len && parser.input[parser.pos] in [u8(` `), `\t`, `\r`, `\n`] {
		parser.pos++
	}
}

fn (mut parser Parser) peek() u8 {
	parser.skip_space()
	if parser.pos >= parser.input.len {
		return 0
	}
	return parser.input[parser.pos]
}

fn (mut parser Parser) parse_expression(depth int) f64 {
	if parser.error_kind != .none {
		return 0.0
	}
	mut left := parser.parse_term(depth)
	for parser.error_kind == .none {
		operator := parser.peek()
		if operator != `+` && operator != `-` {
			break
		}
		operator_position := parser.pos + 1
		parser.pos++
		right := parser.parse_term(depth)
		if parser.error_kind != .none {
			return 0.0
		}
		left = parser.apply_binary(operator, left, right, operator_position)
	}
	return left
}

fn (mut parser Parser) parse_term(depth int) f64 {
	if parser.error_kind != .none {
		return 0.0
	}
	mut left := parser.parse_factor(depth)
	for parser.error_kind == .none {
		operator := parser.peek()
		if operator != `*` && operator != `/` && operator != `%` {
			break
		}
		operator_position := parser.pos + 1
		parser.pos++
		right := parser.parse_factor(depth)
		if parser.error_kind != .none {
			return 0.0
		}
		left = parser.apply_binary(operator, left, right, operator_position)
	}
	return left
}

fn (mut parser Parser) parse_factor(depth int) f64 {
	if parser.error_kind != .none {
		return 0.0
	}
	if depth > max_nesting_depth {
		return parser.fail(.invalid_expression, 'expression nesting is too deep', parser.pos + 1)
	}
	current := parser.peek()
	if current == `+` || current == `-` {
		parser.pos++
		value := parser.parse_factor(depth + 1)
		if parser.error_kind != .none {
			return 0.0
		}
		return if current == `-` { -value } else { value }
	}
	if current == `(` {
		parser.pos++
		value := parser.parse_expression(depth + 1)
		if parser.error_kind != .none {
			return 0.0
		}
		if parser.peek() != `)` {
			return parser.fail(.invalid_expression, 'expected closing parenthesis', parser.pos + 1)
		}
		parser.pos++
		return value
	}
	return parser.parse_number()
}

fn (mut parser Parser) parse_number() f64 {
	start := parser.pos
	separator := if parser.locale == .en { u8(`.`) } else { u8(`,`) }
	mut digits := 0
	mut separator_seen := false
	for parser.pos < parser.input.len {
		current := parser.input[parser.pos]
		if current >= `0` && current <= `9` {
			digits++
			parser.pos++
			continue
		}
		if current == separator && !separator_seen {
			separator_seen = true
			parser.pos++
			continue
		}
		break
	}
	if digits == 0 {
		return parser.fail(.invalid_expression, 'expected a number', start + 1)
	}
	normalized := parser.input[start..parser.pos].replace(separator.ascii_str(), '.')
	value := strconv.atof64(normalized) or {
		return parser.fail(.non_finite, 'number is outside the finite range', start + 1)
	}
	if !math.is_finite(value) {
		return parser.fail(.non_finite, 'number is outside the finite range', start + 1)
	}
	return value
}

fn (mut parser Parser) apply_binary(operator u8, left f64, right f64, position int) f64 {
	if (operator == `/` || operator == `%`) && right == 0.0 {
		return parser.fail(.divide_by_zero, 'division or remainder by zero', position)
	}
	value := match operator {
		`+` { left + right }
		`-` { left - right }
		`*` { left * right }
		`/` { left / right }
		`%` { math.fmod(left, right) }
		else { 0.0 }
	}

	if !math.is_finite(value) {
		return parser.fail(.non_finite, 'arithmetic result is not finite', position)
	}
	return value
}

// evaluate parses and evaluates arithmetic without eval or expression execution.
pub fn evaluate(input string, locale Locale) Calculation {
	if input.len > max_expression_bytes {
		return Calculation{
			error_kind:    .invalid_expression
			error_message: 'expression exceeds ${max_expression_bytes} bytes'
			position:      0
		}
	}
	mut parser := Parser{
		input:  input
		locale: locale
	}
	value := parser.parse_expression(0)
	if parser.error_kind == .none && parser.peek() != 0 {
		parser.fail(.invalid_expression, 'unexpected trailing input', parser.pos + 1)
	}
	return Calculation{
		value:         if parser.error_kind == .none { value } else { 0.0 }
		error_kind:    parser.error_kind
		error_message: parser.error_message
		position:      parser.error_position
	}
}

// format_value emits deterministic decimal text for the selected locale.
pub fn format_value(value f64, locale Locale) string {
	text := strconv.ftoa_long_64(value)
	return if locale == .ru { text.replace('.', ',') } else { text }
}

// CalculatorState retains a result only while the latest submission succeeds.
pub struct CalculatorState {
pub mut:
	locale Locale
mut:
	last_result f64
	has_result  bool
}

// submit clears stale state before evaluating one expression.
pub fn (mut state CalculatorState) submit(expression string) Calculation {
	state.has_result = false
	result := evaluate(expression, state.locale)
	if result.ok() {
		state.last_result = result.value
		state.has_result = true
	}
	return result
}

// clear_result explicitly removes the displayed result.
pub fn (mut state CalculatorState) clear_result() {
	state.last_result = 0.0
	state.has_result = false
}

// result returns the current result only after a successful submission.
pub fn (state &CalculatorState) result() !f64 {
	if !state.has_result {
		return error('result unavailable')
	}
	return state.last_result
}
