import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/app_info.dart';

/// Lỗi có thông báo tiếng Việt dễ hiểu để hiển thị thẳng cho người dùng.
class AppException implements Exception {
  const AppException(this.message, {this.isNetwork = false});
  final String message;
  final bool isNetwork;

  @override
  String toString() => message;
}

/// Thông báo chung khi máy chủ chậm/bận hoặc mất mạng.
const busyMessage = 'Máy chủ dữ liệu đang bận hoặc phản hồi chậm. Bác/Cô/Chú vui lòng thử lại sau giây lát.';

/// Địa chỉ proxy. Đổi khi chạy: --dart-define=PROXY_URL=https://proxy-cua-ban.example
/// Mặc định: máy ảo Android gọi máy tính qua 10.0.2.2, bản web gọi localhost.
String defaultProxyUrl() {
  const fromEnv = String.fromEnvironment('PROXY_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  return kIsWeb ? 'http://localhost:8787' : 'http://10.0.2.2:8787';
}

/// Bộ nhớ đệm trong RAM: cùng địa chỉ + tham số trong [ttl] thì trả kết quả cũ, không gửi request mới.
class MemoryCache {
  MemoryCache({this.ttl = const Duration(seconds: 60), DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Duration ttl;
  final DateTime Function() _now;
  final _entries = <String, (DateTime, Map<String, dynamic>)>{};

  Map<String, dynamic>? get(String key) {
    final e = _entries[key];
    if (e == null) return null;
    if (_now().difference(e.$1) >= ttl) {
      _entries.remove(key);
      return null;
    }
    return e.$2;
  }

  void set(String key, Map<String, dynamic> value) {
    if (_entries.length > 200) _entries.remove(_entries.keys.first);
    _entries[key] = (_now(), value);
  }

  void clear() => _entries.clear();
}

/// Tầng mạng duy nhất của app: chỉ nói chuyện với backend proxy (proxy mới gọi Transitous).
class ProxyApiClient {
  ProxyApiClient({http.Client? client, String? baseUrl, MemoryCache? cache, this.timeout = const Duration(seconds: 25)})
    : _client = client ?? http.Client(),
      _cache = cache ?? MemoryCache(),
      baseUrl = baseUrl ?? defaultProxyUrl();

  final http.Client _client;
  final MemoryCache _cache;
  final String baseUrl;
  final Duration timeout;

  Future<Map<String, dynamic>> getJson(
    String path,
    Map<String, String?> query, {
    bool forceRefresh = false,
  }) async {
    final params = Map.fromEntries(
      query.entries.where((e) => e.value != null && e.value!.isNotEmpty).map((e) => MapEntry(e.key, e.value!)).toList()
        ..sort((a, b) => a.key.compareTo(b.key)),
    );
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params);
    final key = uri.toString();
    if (!forceRefresh) {
      final cached = _cache.get(key);
      if (cached != null) return cached;
    }

    http.Response res;
    try {
      res = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              // Trình duyệt không cho đặt User-Agent; trên điện thoại thì gửi để dễ nhận diện.
              if (!kIsWeb) 'User-Agent': AppInfo.userAgent,
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const AppException(busyMessage, isNetwork: true);
    } catch (_) {
      throw const AppException(busyMessage, isNetwork: true);
    }

    Map<String, dynamic>? body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && body != null) {
      _cache.set(key, body);
      return body;
    }
    if (res.statusCode >= 500 || res.statusCode == 429 || body == null) {
      throw const AppException(busyMessage, isNetwork: true);
    }
    final serverMessage = (body['error'] as Map?)?['message'] as String?;
    throw AppException(serverMessage ?? busyMessage);
  }
}
