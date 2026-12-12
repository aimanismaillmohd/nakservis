/// Date and time text for Malaysian users, without extra packages.
library;

import 'i18n.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `2026-12-12` → `Sat, 12 Dec 2026`.
String formatDay(String ymd) {
  final d = DateTime.tryParse(ymd);
  if (d == null) return ymd;
  return '${tr(_weekdays[d.weekday - 1])}, ${d.day} ${tr(_months[d.month - 1])} ${d.year}';
}

/// `DateTime` → `2026-12-12` (its own calendar day).
String toYmd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// `14:30` → `2:30 pm`.
String formatTime(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length < 2) return hhmm;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts[1].padLeft(2, '0');
  final suffix = h < 12 ? 'am' : 'pm';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$m $suffix';
}

/// Time left until [deadline]: `1 h 25 min`, `12 min`, `less than a minute`, or `expired`.
String formatRemaining(DateTime deadline, {DateTime? now}) {
  final left = deadline.difference(now ?? DateTime.now());
  if (left.isNegative || left == Duration.zero) return tr('expired');
  final minutes = left.inMinutes;
  if (minutes < 1) return tr('less than a minute');
  if (minutes < 60) return tr('{0} min', [minutes]);
  final rest = minutes % 60;
  return rest == 0 ? tr('{0} h', [minutes ~/ 60]) : tr('{0} h {1} min', [minutes ~/ 60, rest]);
}

/// Sen → `RM 1,234.50`.
String formatRinggit(int sen) {
  final negative = sen < 0;
  final abs = sen.abs();
  final whole = (abs ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  final cents = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}RM $whole.$cents';
}

/// What a person types (`120`, `120.5`, `1,200.50`, `RM 80`) → sen, or null if it is not an amount.
int? parseRinggit(String text) {
  final cleaned = text.trim().replaceAll(RegExp(r'^RM\s*', caseSensitive: false), '').replaceAll(',', '');
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final cents = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return int.parse(parts[0]) * 100 + cents;
}

/// `just now`, `5 min ago`, `3 h ago`, `yesterday`, then the date.
String formatAgo(DateTime time, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.inMinutes < 1) return tr('just now');
  if (diff.inMinutes < 60) return tr('{0} min ago', [diff.inMinutes]);
  if (diff.inHours < 24) return tr('{0} h ago', [diff.inHours]);
  if (diff.inDays == 1) return tr('yesterday');
  return formatDay(toYmd(time));
}
