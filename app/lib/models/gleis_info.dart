/// Thông tin đường ray (Gleis) từ DB RIS::Boards qua Cloudflare Worker proxy.
class GleisInfo {
  const GleisInfo({
    this.plannedGleis,
    this.actualGleis,
    this.isChanged = false,
    this.delayMinutes = 0,
  });

  final String? plannedGleis;
  final String? actualGleis;
  final bool isChanged;
  final int delayMinutes;

  String? get effectiveGleis {
    final actual = actualGleis?.trim();
    if (actual != null && actual.isNotEmpty) return actual;
    final planned = plannedGleis?.trim();
    return (planned != null && planned.isNotEmpty) ? planned : null;
  }

  static String? _clean(Object? v) {
    if (v is! String) return null;
    final s = v.trim();
    return s.isEmpty ? null : s;
  }

  factory GleisInfo.fromJson(Map<String, dynamic> json) {
    final planned = _clean(json['plannedGleis'] ?? json['planned_gleis']);
    final actual = _clean(json['actualGleis'] ?? json['actual_gleis']);
    final changed =
        json['isChanged'] == true ||
        json['is_changed'] == true ||
        (planned != null && actual != null && planned != actual);
    final delay = ((json['delayMinutes'] ?? json['delay_minutes']) as num?)?.toInt() ?? 0;
    return GleisInfo(
      plannedGleis: planned,
      actualGleis: actual,
      isChanged: changed,
      delayMinutes: delay,
    );
  }
}
