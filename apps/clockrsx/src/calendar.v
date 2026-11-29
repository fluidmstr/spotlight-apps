// SPDX-License-Identifier: GPL-2.0-or-later
module main

import strings

// Locale selects English or Russian calendar labels.
pub enum Locale {
	en
	ru
}

// CalendarDate is a proleptic Gregorian date.
pub struct CalendarDate {
pub:
	year  int
	month int
	day   int
}

// CivilDateTime combines a validated date with a wall-clock time.
pub struct CivilDateTime {
pub:
	date   CalendarDate
	hour   int
	minute int
	second int
}

// CalendarMonth describes a month grid with Monday as the first column.
pub struct CalendarMonth {
pub:
	year          int
	month         int
	first_weekday int
	days          int
}

const english_months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
	'September', 'October', 'November', 'December']!
const russian_months = ['январь', 'февраль', 'март', 'апрель', 'май',
	'июнь', 'июль', 'август', 'сентябрь', 'октябрь', 'ноябрь',
	'декабрь']!
const russian_month_genitives = ['января', 'февраля', 'марта', 'апреля',
	'мая', 'июня', 'июля', 'августа', 'сентября', 'октября',
	'ноября', 'декабря']!
const english_weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
	'Sunday']!
const russian_weekdays = ['Понедельник', 'Вторник', 'Среда', 'Четверг',
	'Пятница', 'Суббота', 'Воскресенье']!
const russian_weekday_header = 'Пн Вт Ср Чт Пт Сб Вс'
const month_lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]!
const days_before_month = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]!

// parse_locale parses the supported locale identifiers.
pub fn parse_locale(value string) !Locale {
	return match value.trim_space().to_lower() {
		'en' { Locale.en }
		'ru' { Locale.ru }
		else { error('locale must be en or ru') }
	}
}

// is_leap_year applies the Gregorian century rules.
pub fn is_leap_year(year int) bool {
	return year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

// days_in_month validates a year and month and returns its length.
pub fn days_in_month(year int, month int) !int {
	if year < 1 || year > 9999 {
		return error('year must be between 1 and 9999')
	}
	if month < 1 || month > 12 {
		return error('month must be between 1 and 12')
	}
	return month_lengths[month - 1] + if month == 2 && is_leap_year(year) {
		1
	} else {
		0
	}
}

// create_date validates all fields without normalizing invalid input.
pub fn create_date(year int, month int, day int) !CalendarDate {
	length := days_in_month(year, month)!
	if day < 1 || day > length {
		return error('day must be between 1 and ${length}')
	}
	return CalendarDate{
		year:  year
		month: month
		day:   day
	}
}

// create_datetime validates date and wall-clock fields.
pub fn create_datetime(year int, month int, day int, hour int, minute int, second int) !CivilDateTime {
	date := create_date(year, month, day)!
	if hour < 0 || hour > 23 {
		return error('hour must be between 0 and 23')
	}
	if minute < 0 || minute > 59 {
		return error('minute must be between 0 and 59')
	}
	if second < 0 || second > 59 {
		return error('second must be between 0 and 59')
	}
	return CivilDateTime{
		date:   date
		hour:   hour
		minute: minute
		second: second
	}
}

// month_grid returns validated month metadata for rendering.
pub fn month_grid(year int, month int) !CalendarMonth {
	days := days_in_month(year, month)!
	date := create_date(year, month, 1)!
	return CalendarMonth{
		year:          year
		month:         month
		first_weekday: day_of_week(date)!
		days:          days
	}
}

// day_of_week returns Monday=0 through Sunday=6.
pub fn day_of_week(date CalendarDate) !int {
	create_date(date.year, date.month, date.day)!
	prior_year := date.year - 1
	mut days := prior_year * 365 + prior_year / 4 - prior_year / 100 + prior_year / 400
	days += days_before_month[date.month - 1]
	if date.month > 2 && is_leap_year(date.year) {
		days++
	}
	days += date.day - 1
	return days % 7
}

// format_date renders a localized long date.
pub fn format_date(date CalendarDate, locale Locale) !string {
	weekday := day_of_week(date)!
	if locale == .en {
		return '${english_weekdays[weekday]}, ${date.day} ${english_months[date.month - 1]} ${date.year}'
	}
	return '${russian_weekdays[weekday]}, ${date.day} ${russian_month_genitives[date.month - 1]} ${date.year}'
}

// format_datetime renders a localized date and 24-hour time.
pub fn format_datetime(value CivilDateTime, locale Locale) !string {
	return '${format_date(value.date, locale)!}, ${value.hour:02d}:${value.minute:02d}:${value.second:02d}'
}

// format_month renders a complete Monday-first month grid.
pub fn format_month(year int, month int, locale Locale) !string {
	grid := month_grid(year, month)!
	mut out := strings.new_builder(256)
	if locale == .en {
		out.write_string('${english_months[month - 1]} ${year}\n')
		out.write_string('Mon Tue Wed Thu Fri Sat Sun\n')
	} else {
		out.write_string('${russian_months[month - 1]} ${year}\n')
		out.write_string('${russian_weekday_header}\n')
	}
	mut cells := grid.first_weekday + grid.days
	cells += (7 - cells % 7) % 7
	mut row := strings.new_builder(28)
	for index in 0 .. cells {
		if index < grid.first_weekday || index >= grid.first_weekday + grid.days {
			row.write_string('    ')
		} else {
			day := index - grid.first_weekday + 1
			row.write_string('${day:2d} ')
		}
		if (index + 1) % 7 == 0 {
			out.write_string(row.str().trim_right(' '))
			out.write_string('\n')
			row = strings.new_builder(28)
		}
	}
	return out.str()
}
