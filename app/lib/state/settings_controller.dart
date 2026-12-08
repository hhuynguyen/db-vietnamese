import 'package:flutter/foundation.dart';

import '../data/local/preferences_store.dart';
import '../domain/models/station.dart';

/// Ba mức cỡ chữ: A- (thường), A+ (lớn), A++ (rất lớn). Chữ gốc đã lớn (18sp).
enum FontLevel {
  normal('A−', 'Cỡ chữ thường', 1.0),
  large('A+', 'Cỡ chữ lớn', 1.25),
  extraLarge('A++', 'Cỡ chữ rất lớn', 1.5);

  const FontLevel(this.label, this.semanticLabel, this.factor);
  final String label;
  final String semanticLabel;
  final double factor;
}

class SettingsController extends ChangeNotifier {
  SettingsController(this._store) {
    final saved = _store.fontLevel;
    if (saved != null && saved >= 0 && saved < FontLevel.values.length) {
      _fontLevel = FontLevel.values[saved];
    }
    _favorites = _store.favorites;
    _recent = _store.recent;
  }

  final PreferencesStore _store;

  FontLevel _fontLevel = FontLevel.normal;
  FontLevel get fontLevel => _fontLevel;

  Future<void> setFontLevel(FontLevel level) async {
    if (level == _fontLevel) return;
    _fontLevel = level;
    notifyListeners();
    await _store.setFontLevel(level.index);
  }

  List<Station> _favorites = const [];
  List<Station> _recent = const [];

  /// Ga quen thuộc của người dùng; nếu chưa lưu ga nào thì hiện các ga lớn.
  List<Station> get quickStations => _favorites.isNotEmpty ? _favorites : defaultFavoriteStations;
  List<Station> get favorites => List.unmodifiable(_favorites);
  List<Station> get recent => List.unmodifiable(_recent);

  bool isFavorite(Station s) => _favorites.any((f) => f.sameAs(s));

  Future<void> toggleFavorite(Station s) async {
    if (s.isMyLocation) return; // tọa độ thay đổi theo chỗ đứng, không lưu làm ga quen thuộc
    _favorites = isFavorite(s) ? _favorites.where((f) => !f.sameAs(s)).toList() : [..._favorites, s].take(8).toList();
    notifyListeners();
    await _store.setFavorites(_favorites);
  }

  Future<void> rememberRecent(Station s) async {
    if (s.isMyLocation) return;
    _recent = [s, ..._recent.where((r) => !r.sameAs(s))].take(5).toList();
    notifyListeners();
    await _store.setRecent(_recent);
  }
}
