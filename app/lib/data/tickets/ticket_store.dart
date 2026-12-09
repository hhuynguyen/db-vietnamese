import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ticket.dart';

/// Lưu vé ngay trên điện thoại: danh sách vé trong SharedPreferences,
/// ảnh vé chép vào thư mục riêng của app (không cần tài khoản, không gửi đi đâu).
abstract class TicketStore {
  Future<List<Ticket>> load();

  /// Chép ảnh từ [sourcePath] vào kho của app, trả về đường dẫn mới.
  Future<String> importImage(String sourcePath, String id);

  /// Lưu dữ liệu ảnh trực tiếp (khi tải tệp hoặc render PDF).
  Future<String> importBytes(Uint8List bytes, String ext, String id);

  Future<void> save(List<Ticket> tickets);

  Future<void> deleteImage(String path);
}

class LocalTicketStore implements TicketStore {
  LocalTicketStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kTickets = 'tickets';

  static Future<LocalTicketStore> open() async => LocalTicketStore(await SharedPreferences.getInstance());

  @override
  Future<List<Ticket>> load() async {
    final out = <Ticket>[];
    for (final raw in _prefs.getStringList(_kTickets) ?? const <String>[]) {
      try {
        final t = Ticket.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        final validImage = kIsWeb ? t.imagePath.startsWith('data:') : File(t.imagePath).existsSync();
        if (t.isBarcode || validImage) out.add(t);
      } catch (_) {
        // Bỏ qua bản ghi hỏng thay vì làm app lỗi.
      }
    }
    return out;
  }

  @override
  Future<String> importImage(String sourcePath, String id) async {
    if (kIsWeb) {
      throw UnsupportedError('Web không đọc trực tiếp đường dẫn File; hãy dùng importBytes.');
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}tickets');
    await dir.create(recursive: true);
    final dot = sourcePath.lastIndexOf('.');
    final ext = dot > 0 && sourcePath.length - dot <= 5 ? sourcePath.substring(dot) : '.jpg';
    final target = '${dir.path}${Platform.pathSeparator}$id$ext';
    await File(sourcePath).copy(target);
    return target;
  }

  @override
  Future<String> importBytes(Uint8List bytes, String ext, String id) async {
    final cleanExt = ext.startsWith('.') ? ext.toLowerCase() : '.${ext.toLowerCase()}';
    if (kIsWeb) {
      final mime = switch (cleanExt) {
        '.png' => 'image/png',
        '.webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      return 'data:$mime;base64,${base64Encode(bytes)}';
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}tickets');
    await dir.create(recursive: true);
    final target = '${dir.path}${Platform.pathSeparator}$id$cleanExt';
    await File(target).writeAsBytes(bytes, flush: true);
    return target;
  }

  @override
  Future<void> save(List<Ticket> tickets) =>
      _prefs.setStringList(_kTickets, [for (final t in tickets) jsonEncode(t.toJson())]);

  @override
  Future<void> deleteImage(String path) async {
    if (kIsWeb || path.isEmpty || path.startsWith('data:')) return;
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
