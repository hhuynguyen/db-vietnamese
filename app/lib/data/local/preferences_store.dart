import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/station.dart';

/// Lưu cài đặt cục bộ: cỡ chữ, ga quen thuộc, ga tìm gần đây.
class PreferencesStore {
  PreferencesStore(this._prefs);
  final SharedPreferences _prefs;

  static Future<PreferencesStore> open() async => PreferencesStore(await SharedPreferences.getInstance());

  static const _kFontLevel = 'font_level';
  static const _kFavorites = 'favorite_stations';
  static const _kRecent = 'recent_stations';

  int? get fontLevel => _prefs.getInt(_kFontLevel);
  Future<void> setFontLevel(int level) => _prefs.setInt(_kFontLevel, level);

  List<Station> _readStations(String key) {
    final raw = _prefs.getStringList(key) ?? const [];
    final out = <Station>[];
    for (final s in raw) {
      try {
        out.add(Station.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Bỏ qua bản ghi hỏng thay vì làm app lỗi.
      }
    }
    return out;
  }

  Future<void> _writeStations(String key, List<Station> list) =>
      _prefs.setStringList(key, [for (final s in list) jsonEncode(s.toJson())]);

  List<Station> get favorites => _readStations(_kFavorites);
  Future<void> setFavorites(List<Station> list) => _writeStations(_kFavorites, list);

  List<Station> get recent => _readStations(_kRecent);
  Future<void> setRecent(List<Station> list) => _writeStations(_kRecent, list);
}
