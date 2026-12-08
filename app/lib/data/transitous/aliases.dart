/// Gợi ý tên ga: cho phép gõ theo cách quen thuộc với người Việt (không dấu Umlaut, tên tiếng Anh/Việt,
/// "ga trung tâm"…) rồi chuyển sang tên tiếng Đức. Bản Dart của proxy/src/aliases.js.
library;

RegExp _re(String pattern) => RegExp(pattern, caseSensitive: false, unicode: true);

final _cityAliases = <(RegExp, String)>[
  (_re(r'\b(munich|muenchen|munchen|mu ních|muních)\b'), 'München'),
  (_re(r'\b(cologne|koeln|koln)\b'), 'Köln'),
  (_re(r'\b(nuremberg|nuernberg|nurnberg)\b'), 'Nürnberg'),
  (_re(r'\b(dusseldorf|duesseldorf)\b'), 'Düsseldorf'),
  (_re(r'\b(hanover|hannover)\b'), 'Hannover'),
  (_re(r'\b(wuerzburg|wurzburg)\b'), 'Würzburg'),
  (_re(r'\b(saarbrucken|saarbruecken)\b'), 'Saarbrücken'),
  (_re(r'\b(lubeck|luebeck)\b'), 'Lübeck'),
  (_re(r'\b(gottingen|goettingen)\b'), 'Göttingen'),
  (_re(r'\b(osnabruck|osnabrueck)\b'), 'Osnabrück'),
  (_re(r'\b(munster|muenster)\b'), 'Münster'),
  (_re(r'\b(tubingen|tuebingen)\b'), 'Tübingen'),
  (_re(r'\b(furth|fuerth)\b'), 'Fürth'),
];

final _stationWords = <(RegExp, String)>[
  // "ga trung tâm", "ga chính", "nhà ga chính", "central station", "main station" -> Hbf
  (_re(r'(nhà\s+)?ga\s+(trung\s+tâm|trung\s+tam|chính|chinh|lớn|lon)'), 'Hbf'),
  (_re(r'\b(central|main)\s+station\b'), 'Hbf'),
  (_re(r'\bsân\s+bay\b|\bsan\s+bay\b|\bairport\b'), 'Flughafen'),
  (_re(r'^\s*(nhà\s+)?ga\s+'), ''),
];

/// Chuẩn hóa chuỗi người dùng gõ thành truy vấn tên ga tiếng Đức.
String toGermanQuery(String? input) {
  var q = (input ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (q.isEmpty) return '';
  for (final (re, rep) in _stationWords) {
    q = q.replaceAll(re, rep);
  }
  for (final (re, rep) in _cityAliases) {
    q = q.replaceAll(re, rep);
  }
  // "Hbf München" -> "München Hbf" để khớp cách đặt tên ga ở Đức.
  final m = _re(r'^Hbf\s+(.+)$').firstMatch(q);
  if (m != null) q = '${m.group(1)} Hbf';
  return q.replaceAll(RegExp(r'\s+'), ' ').trim();
}
