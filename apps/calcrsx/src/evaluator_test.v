// SPDX-License-Identifier: GPL-2.0-or-later
module main

fn assert_value(expression string, locale Locale, expected f64) {
	result := evaluate(expression, locale)
	assert result.ok(), '${expression}: ${result.error_code()} ${result.error_text()}'
	assert result.value == expected
}

fn test_precedence_parentheses_unary_and_remainder() {
	assert_value('2 + 3 * 4', .en, 14)
	assert_value('(2 + 3) * 4', .en, 20)
	assert_value('20 / 4 / 2', .en, 2.5)
	assert_value('--2 + +3', .en, 5)
	assert_value('-(2 + 3) * -2', .en, 10)
	assert_value('17 % 5', .en, 2)
	assert_value('-17 % 5', .en, -2)
}

fn test_locale_decimal_separators() {
	assert_value('12,5 + 7,5', .ru, 20)
	assert_value('12.5 + 7.5', .en, 20)
	assert_value('.5 + 1.', .en, 1.5)
	assert !evaluate('1,5 + 2', .en).ok()
	assert !evaluate('1.5 + 2', .ru).ok()
	assert format_value(12.5, .ru) == '12,5'
}

fn test_divide_by_zero_is_deterministic() {
	for expression in ['1/0', '1/-0.0', '5%0'] {
		result := evaluate(expression, .en)
		assert !result.ok()
		assert result.error_code() == 'divide-by-zero'
		assert result.position > 0
	}
}

fn test_malformed_input_and_limits() {
	for expression in ['', '1+', '(1+2', '1 2', '1..2', '2**3', '()', '1,2,3'] {
		result := evaluate(expression, .en)
		assert !result.ok(), 'accepted malformed input: ${expression}'
		assert result.error_code() == 'invalid-expression'
	}
	long := evaluate('1'.repeat(max_expression_bytes + 1), .en)
	assert long.error_code() == 'invalid-expression'
	deep :=
		evaluate('('.repeat(max_nesting_depth + 2) + '1' + ')'.repeat(max_nesting_depth + 2), .en)
	assert deep.error_code() == 'invalid-expression'
	assert deep.error_message.contains('nesting')
}

fn test_overflow_and_non_finite_results() {
	results := [
		evaluate('9'.repeat(309), .en),
		evaluate('9'.repeat(200) + '*' + '9'.repeat(200), .en),
		evaluate('9'.repeat(309) + '-(-' + '9'.repeat(309) + ')', .en),
	]
	for result in results {
		assert !result.ok()
		assert result.error_code() == 'non-finite'
	}
}

fn test_stale_result_is_cleared_on_error_and_clear() {
	mut state := CalculatorState{}
	first := state.submit('6 * 7')
	assert first.ok()
	assert state.result()! == 42
	failed := state.submit('1 / 0')
	assert !failed.ok()
	state.result() or {
		assert err.msg() == 'result unavailable'
		return
	}
	assert false
}

fn test_clear_and_version_embedding() {
	mut state := CalculatorState{}
	assert state.submit('9').ok()
	state.clear_result()
	state.result() or { return }
	assert false
	assert app_version == '0.1.0'
	assert collection_version.len > 0
}
