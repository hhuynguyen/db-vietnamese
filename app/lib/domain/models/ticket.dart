/// Một vé lưu trên máy: ảnh chụp/tệp vé hoặc mã QR/Aztec quét được cùng vài dòng ghi chú.
class Ticket {
  const Ticket({
    required this.id,
    required this.title,
    required this.imagePath,
    required this.createdAt,
    this.holder,
    this.validUntil,
    this.barcodeData,
    this.barcodeFormat,
  });

  final String id;

  /// Ví dụ: "Vé Tháng Deutschlandticket".
  final String title;

  /// Tên người dùng vé, ví dụ "Bác Huy" (không bắt buộc).
  final String? holder;

  /// Ngày cuối còn hiệu lực (không bắt buộc).
  final DateTime? validUntil;

  /// Đường dẫn ảnh vé trong thư mục riêng của app (hoặc `''` nếu là vé mã vạch).
  final String imagePath;
  final DateTime createdAt;

  /// Nội dung mã vạch/QR (khi thêm bằng quét camera) và định dạng ('qr' | 'aztec').
  final String? barcodeData;
  final String? barcodeFormat;

  bool get isBarcode => barcodeData != null && barcodeData!.isNotEmpty;

  /// Còn hạn nếu chưa qua hết ngày [validUntil]. Không ghi hạn => coi như còn dùng.
  bool isValidOn(DateTime now) {
    final v = validUntil;
    if (v == null) return true;
    final endOfDay = DateTime(v.year, v.month, v.day).add(const Duration(days: 1));
    return now.isBefore(endOfDay);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    if (holder != null) 'holder': holder,
    if (validUntil != null) 'validUntil': validUntil!.toIso8601String(),
    'imagePath': imagePath,
    'createdAt': createdAt.toIso8601String(),
    if (barcodeData != null) 'barcodeData': barcodeData,
    if (barcodeFormat != null) 'barcodeFormat': barcodeFormat,
  };

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
    id: j['id'] as String,
    title: j['title'] as String,
    holder: j['holder'] as String?,
    validUntil: j['validUntil'] == null ? null : DateTime.parse(j['validUntil'] as String),
    imagePath: (j['imagePath'] ?? '') as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    barcodeData: j['barcodeData'] as String?,
    barcodeFormat: j['barcodeFormat'] as String?,
  );
}
