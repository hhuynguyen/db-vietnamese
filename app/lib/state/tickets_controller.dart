import 'package:flutter/foundation.dart';

import '../data/tickets/ticket_store.dart';
import '../domain/models/ticket.dart';

/// Trạng thái tab "Vé Của Tôi".
class TicketsController extends ChangeNotifier {
  TicketsController(this._store);
  final TicketStore _store;

  List<Ticket> tickets = const [];
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      tickets = await _store.load();
      error = null;
    } catch (_) {
      error = 'Không đọc được vé đã lưu. Bác/Cô/Chú vui lòng mở lại ứng dụng.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Thêm vé mới từ ảnh đã chọn. Trả về false nếu không lưu được.
  Future<bool> add({
    required String imageSourcePath,
    required String title,
    String? holder,
    DateTime? validUntil,
  }) async {
    final now = DateTime.now();
    final id = 've_${now.microsecondsSinceEpoch}';
    try {
      final path = await _store.importImage(imageSourcePath, id);
      final t = Ticket(
        id: id,
        title: title.trim().isEmpty ? 'Vé tàu' : title.trim(),
        holder: holder == null || holder.trim().isEmpty ? null : holder.trim(),
        validUntil: validUntil,
        imagePath: path,
        createdAt: now,
      );
      tickets = [t, ...tickets];
      await _store.save(tickets);
      error = null;
      notifyListeners();
      return true;
    } catch (_) {
      error = 'Không lưu được ảnh vé. Bác/Cô/Chú vui lòng thử lại.';
      notifyListeners();
      return false;
    }
  }

  Future<void> remove(Ticket t) async {
    tickets = tickets.where((x) => x.id != t.id).toList();
    notifyListeners();
    try {
      await _store.save(tickets);
      await _store.deleteImage(t.imagePath);
    } catch (_) {
      // Ảnh còn sót không ảnh hưởng người dùng; danh sách đã cập nhật.
    }
  }
}
