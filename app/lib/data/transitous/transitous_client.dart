import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/app_info.dart';
import '../api/proxy_api_client.dart';

/// Lỗi từ Transitous; [kind]: timeout | network | upstream | badRequest | rateLimited.
class TransitousException implements Exception {
  const TransitousException(this.kind, [this.status]);
  final String kind;
  final int? status;

  @override
  String toString() => 'TransitousException($kind, $status)';
}

/// Gọi thẳng Transitous API, tuân thủ chính sách sử dụng (FOSS, phi thương mại):
///  * chỉ gọi máy chủ công khai https://api.transitous.org/api/ (không cho cấu hình địa chỉ khác);
///  * gửi User-Agent định danh app + link mã nguồn (trình duyệt không cho đặt User-Agent);
///  * cùng tham số trong 60 giây dùng bộ nhớ đệm, gộp yêu cầu trùng đang chạy, chỉ thử lại 1 lần.
class TransitousClient {
  TransitousClient({http.Client? client, this.timeout = const Duration(seconds: 15), DateTime Function()? now})
    : _client = client ?? http.Client(),
      _shortCache = MemoryCache(ttl: const Duration(seconds: 60), now: now),
      _longCache = MemoryCache(ttl: const Duration(hours: 6), now: now);

  static const baseUrl = 'https://api.transitous.org/api';

  final http.Client _client;
  final Duration timeout;
  final MemoryCache _shortCache;

  /// Tên ga gần như không đổi: giữ lâu hơn để càng ít gọi càng tốt.
  final MemoryCache _longCache;
  final _inFlight = <String, Future<Map<String, dynamic>>>{};

  static Uri buildUri(String path, Map<String, String?> params) {
    final entries =
        params.entries
            .where((e) => e.value != null && e.value!.isNotEmpty)
            .map((e) => MapEntry(e.key, e.value!))
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key)); // thứ tự cố định để khóa bộ nhớ đệm ổn định
    return Uri.parse('$baseUrl$path').replace(queryParameters: Map.fromEntries(entries));
  }

  Future<Map<String, dynamic>> getJson(
    String path,
    Map<String, String?> params, {
    bool longCache = false,
    bool forceRefresh = false,
  }) {
    final uri = buildUri(path, params);
    final key = uri.toString();
    final cache = longCache ? _longCache : _shortCache;
    if (!forceRefresh) {
      final hit = cache.get(key);
      if (hit != null) return Future.value(hit);
    }
    // Bấm tìm hai lần liên tiếp: chỉ một yêu cầu tới Transitous.
    final running = _inFlight[key];
    if (running != null) return running;

    final run = () async {
      Map<String, dynamic> data;
      try {
        data = await _fetchOnce(uri);
      } on TransitousException catch (e) {
        if (e.kind == 'badRequest' || e.kind == 'rateLimited') rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 800));
        data = await _fetchOnce(uri);
      }
      cache.set(key, data);
      return data;
    }();
    _inFlight[key] = run;
    return run.whenComplete(() => _inFlight.remove(key));
  }

  Future<Map<String, dynamic>> _fetchOnce(Uri uri) async {
    final http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'Accept': 'application/json', if (!kIsWeb) 'User-Agent': AppInfo.userAgent})
          .timeout(timeout);
    } on TimeoutException {
      throw const TransitousException('timeout');
    } catch (_) {
      throw const TransitousException('network');
    }
    if (res.statusCode == 429) throw const TransitousException('rateLimited', 429);
    if (res.statusCode >= 500) throw TransitousException('upstream', res.statusCode);
    if (res.statusCode >= 400) throw TransitousException('badRequest', res.statusCode);
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      // /v1/geocode trả về mảng: gói lại để dùng chung bộ nhớ đệm.
      return body is List ? {'items': body} : body as Map<String, dynamic>;
    } catch (_) {
      throw const TransitousException('upstream');
    }
  }
}
