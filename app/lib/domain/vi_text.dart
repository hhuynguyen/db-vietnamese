/// Các câu chữ tiếng Việt dùng chung, kèm thuật ngữ tiếng Đức để đối chiếu tại ga.
library;

import '../data/transitous/berlin_time.dart';
import 'models/journey.dart';

String durationText(int minutes) {
  if (minutes < 60) return '$minutes phút';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h giờ' : '$h giờ $m phút';
}

/// Thời lượng gọn cho cột trái dòng thời gian (ví dụ "1g 38p", "2 giờ", "45 phút").
String compactDurationText(int minutes) {
  if (minutes < 60) return '$minutes phút';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h giờ' : '${h}g ${m}p';
}

String trackText(String? track) =>
    track == null || track.isEmpty ? 'Chưa có số đường ray' : 'Đường ray $track (Gleis $track)';

String transfersText(int count) => count == 0 ? 'Đi thẳng, không đổi tàu' : 'Đổi tàu $count lần (Umstieg)';

String delayBadgeText(int delayMin) => 'Trễ $delayMin phút (Verspätung)';

/// Ví dụ: "Dự kiến 14:15 thay vì 14:00 (+15 phút)".
String delayDetailText(TimePoint t) => 'Dự kiến ${t.actualText} thay vì ${t.plannedText} (+${t.delayMin} phút)';

String transferWarningText(Transfer t) {
  if (t.missed) {
    return 'Có thể đã lỡ chuyến nối tại ${t.station} (Anschluss verpasst). '
        'Vui lòng tìm lộ trình thay thế.';
  }
  final minuteText = t.minutes <= 0 ? 'gần như không còn thời gian' : 'chỉ còn ${t.minutes} phút';
  return 'Chuyển tàu gấp: $minuteText để đổi tàu tại ${t.station} (Umstieg). '
      'Bạn có thể bị lỡ chuyến tiếp theo.';
}

String statusText(Journey j) => switch (j.status) {
  JourneyStatus.cancelled => 'Hủy chuyến (Zugausfall)',
  JourneyStatus.missedTransfer => 'Lỡ chuyến nối (Anschluss verpasst)',
  JourneyStatus.delayed => delayBadgeText(j.departure.delayMin > 0 ? j.departure.delayMin : j.arrival.delayMin),
  JourneyStatus.onTime => j.hasRealtime ? 'Đúng giờ' : 'Theo lịch trình',
};

const _weekdays = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];

String _two(int n) => n.toString().padLeft(2, '0');

/// Ví dụ: "Thứ Hai, 08.12 lúc 14:30" (ngày.tháng theo cách viết ở Đức).
String dateTimeText(DateTime t) =>
    '${_weekdays[t.weekday - 1]}, ${_two(t.day)}.${_two(t.month)} lúc ${_two(t.hour)}:${_two(t.minute)}';

/// Ví dụ: "31.12.2026".
String dateText(DateTime t) => '${_two(t.day)}.${_two(t.month)}.${t.year}';

/// Trả về "dd.MM.yyyy" theo giờ Đức nếu [point] khác ngày hiện tại ([now]); null nếu cùng ngày hoặc thiếu giờ.
String? differentDateText(TimePoint point, {DateTime? now}) {
  final dt = point.actual ?? point.planned;
  if (dt == null) return null;
  final b = toBerlin(dt);
  final today = toBerlin(now ?? DateTime.now());
  if (b.year == today.year && b.month == today.month && b.day == today.day) return null;
  return dateText(b);
}

/// Nhãn ngày hiển thị cạnh giờ chuyến nếu giờ đi hoặc giờ đến rơi vào ngày khác hôm nay.
String? journeyDateLabel(Journey j, {DateTime? now}) {
  final dep = differentDateText(j.departure, now: now);
  final arr = differentDateText(j.arrival, now: now);
  if (dep == null && arr == null) return null;
  if (dep != null && (arr == null || arr == dep)) return dep;
  if (dep == null && arr != null) return 'đến $arr';
  return '$dep → $arr';
}
