/// Nhóm loại phương tiện (Verkehrsmittel) để lọc kết quả, khớp với tham số `modes` của proxy.
enum TransitGroup {
  fast('fast', 'Tàu Nhanh', 'ICE / IC / EC'),
  regional('regional', 'Tàu Địa Phương', 'RE / RB / S-Bahn'),
  local('local', 'Tàu Điện & Xe Buýt', 'U-Bahn / Tram / Bus');

  const TransitGroup(this.code, this.label, this.labelDe);
  final String code;
  final String label;
  final String labelDe;

  /// Chuỗi gửi lên proxy; null = mọi phương tiện.
  static String? toQuery(Set<TransitGroup> groups) {
    if (groups.isEmpty || groups.length == TransitGroup.values.length) return null;
    final list = groups.toList()..sort((a, b) => a.index.compareTo(b.index));
    return list.map((g) => g.code).join(',');
  }
}
