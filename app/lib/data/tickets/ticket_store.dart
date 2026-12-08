import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ticket.dart';

/// Lưu vé ngay trên điện thoại: danh sách vé trong SharedPreferences,
/// ảnh vé chép vào thư mục riêng của app (không cần tài khoản, không gửi đi đâu).
abstract class TicketStore {
  Future<List<Ticket>> load();

  /// Chép ảnh từ [sourcePath] vào kho của app, trả về đường dẫn mới.
  Future<String> importImage(String sourcePath, String id);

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
        if (File(t.imagePath).existsSync()) out.add(t);
      } catch (_) {
        // Bỏ qua bản ghi hỏng thay vì làm app lỗi.
      }
    }
    return out;
  }

  @override
  Future<String> importImage(String sourcePath, String id) async {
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
  Future<void> save(List<Ticket> tickets) =>
      _prefs.setStringList(_kTickets, [for (final t in tickets) jsonEncode(t.toJson())]);

  @override
  Future<void> deleteImage(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
