import 'package:intl/intl.dart';

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// `₹ 1,23,456` in Indian digit grouping.
String inr(num value) {
  return NumberFormat.currency(locale: 'en_IN', symbol: '₹ ', decimalDigits: 0).format(value);
}

/// `2026-12-29` -> `29 Dec 2026`. Returns the input unchanged if it is not a date.
String formatDate(String iso) {
  final raw = iso.trim();
  if (raw.isEmpty) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return '${parsed.day} ${_months[parsed.month - 1]} ${parsed.year}';
}

/// `2026-12` -> `Dec 2026`; anything else is returned as-is.
String formatMonth(String value) {
  final raw = value.trim();
  if (raw.isEmpty) return '—';
  final match = RegExp(r'^(\d{4})-(\d{1,2})').firstMatch(raw);
  if (match == null) return raw;
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  if (year == null || month == null || month < 1 || month > 12) return raw;
  return '${_months[month - 1]} $year';
}

/// `2026-12-29` -> `29 Dec` (short, for dense lists).
String formatDayMonth(String iso) {
  final parsed = DateTime.tryParse(iso.trim());
  if (parsed == null) return iso;
  return '${parsed.day} ${_months[parsed.month - 1]}';
}

/// `09:12` or `09:12:00` -> `09:12`; empty stays empty.
String formatTime(String value) {
  final raw = value.trim();
  if (raw.isEmpty) return '';
  return raw.length >= 5 ? raw.substring(0, 5) : raw;
}
