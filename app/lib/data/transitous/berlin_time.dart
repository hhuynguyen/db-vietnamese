/// Giờ Đức (Europe/Berlin) không cần gói múi giờ: CET (UTC+1), CEST (UTC+2) từ 01:00 UTC Chủ nhật cuối
/// tháng 3 tới 01:00 UTC Chủ nhật cuối tháng 10 (quy tắc chung của EU).
library;

DateTime _lastSundayUtc(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  return DateTime.utc(year, month, lastDay.day - (lastDay.weekday % 7), 1);
}

/// Độ lệch giờ Đức so với UTC tại thời điểm [utc].
Duration berlinOffset(DateTime utc) {
  final t = utc.toUtc();
  final start = _lastSundayUtc(t.year, 3);
  final end = _lastSundayUtc(t.year, 10);
  return !t.isBefore(start) && t.isBefore(end) ? const Duration(hours: 2) : const Duration(hours: 1);
}

DateTime toBerlin(DateTime utc) {
  final t = utc.toUtc();
  return t.add(berlinOffset(t));
}

String _two(int n) => n.toString().padLeft(2, '0');

/// "HH:mm" theo giờ Đức, null nếu không có giờ.
String? berlinTime(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso);
  if (d == null) return null;
  final b = toBerlin(d);
  return '${_two(b.hour)}:${_two(b.minute)}';
}

/// "yyyy-MM-dd" theo giờ Đức.
String? berlinDate(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso);
  if (d == null) return null;
  final b = toBerlin(d);
  return '${b.year}-${_two(b.month)}-${_two(b.day)}';
}
