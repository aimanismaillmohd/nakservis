/// Date and time text for Malaysian users, without extra packages.
library;

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `2026-12-12` → `Sat, 12 Dec 2026`.
String formatDay(String ymd) {
  final d = DateTime.tryParse(ymd);
  if (d == null) return ymd;
  return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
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
  if (left.isNegative || left == Duration.zero) return 'expired';
  final minutes = left.inMinutes;
  if (minutes < 1) return 'less than a minute';
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}
