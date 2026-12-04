import 'package:flutter/material.dart';

// ───────────────────────── app_colors ─────────────────────────

class AppColors {
  static const bg = Color(0xFF0B0F1C);
  static const card = Color(0xFF151A2C);
  static const border = Color(0xFF242B42);
  static const nav = Color(0xFF12172A);
  static const navOn = Color(0xFF232A4A);
  static const field = Color(0xFF0F1424);
  static const line = Color(0xFF2F3760);
  static const text = Color(0xFFF2F4FA);
  static const muted = Color(0xFF9AA3B8);
  static const primary = Color(0xFF5B52F0);
  static const green = Color(0xFF22C55E);
  static const greenLight = Color(0xFF4ADE80);
  static const red = Color(0xFFF87171);
  static const coral = Color(0xFFCC3F3C);
  static const amber = Color(0xFFFBBF24);
  static const tagBg = Color(0xFF2A2F57);
  static const tagText = Color(0xFFC9CCFF);
}

// ───────────────────────── formatters ─────────────────────────

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const shortDayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

DateTime daysFromToday(int d) =>
    DateUtils.dateOnly(DateTime.now()).add(Duration(days: d));

String fmtDate(DateTime d) => '${d.day} ${monthNames[d.month - 1]}';

String fmtDateLong(DateTime d) =>
    '${shortDayNames[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]}';

String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

extension TimeOfDayMinutes on TimeOfDay {
  int get minutes => hour * 60 + minute;
}

TimeOfDay timeFromMinutes(int m) {
  final c = m < 0 ? 0 : (m > 1439 ? 1439 : m);
  return TimeOfDay(hour: c ~/ 60, minute: c % 60);
}

String durationLabel(int mins) {
  final h = mins ~/ 60;
  final m = mins % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h $m min';
}
