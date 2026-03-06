import 'package:flutter/material.dart';

/// Date in YYYY-MM-DD format for database storage
String toIsoDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// Format date as dd/mm/yyyy
String formatDateDdMmYyyy(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

/// Get Sunday of the week containing [date]
DateTime getWeekStart(DateTime date) {
  final weekday = date.weekday;
  // Dart: 1=Mon, 7=Sun. We want Sunday as start, so subtract weekday % 7
  // Mon=1 -> Sun is -1 day, Tue=2 -> Sun is -2 days, ..., Sun=7 -> Sun is 0 days
  final daysFromSunday = weekday == 7 ? 0 : weekday;
  return DateTime(date.year, date.month, date.day - daysFromSunday);
}

/// Get the 7 days of the week (Sun-Sat) for the week containing [date]
List<DateTime> getWeekDays(DateTime date) {
  final start = getWeekStart(date);
  return List.generate(7, (i) => start.add(Duration(days: i)));
}

/// Check if two dates are the same day
bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Get first day of month
DateTime getMonthStart(DateTime date) {
  return DateTime(date.year, date.month, 1);
}

/// Get last day of month
DateTime getMonthEnd(DateTime date) {
  return DateTime(date.year, date.month + 1, 0);
}

/// Get all days in the month containing [date]
List<DateTime> getMonthDays(DateTime date) {
  final start = getMonthStart(date);
  final end = getMonthEnd(date);
  final days = <DateTime>[];
  for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
    days.add(d);
  }
  return days;
}
