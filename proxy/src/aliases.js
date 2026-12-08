// Gợi ý tên ga: cho phép người dùng gõ theo cách quen thuộc với người Việt
// (không dấu Umlaut, tên tiếng Anh/Việt, "ga trung tâm"...) rồi chuyển sang tên tiếng Đức.

const CITY_ALIASES = [
  [/\b(munich|muenchen|munchen|mu ních|muních)\b/giu, 'München'],
  [/\b(cologne|koeln|koln)\b/giu, 'Köln'],
  [/\b(nuremberg|nuernberg|nurnberg)\b/giu, 'Nürnberg'],
  [/\b(dusseldorf|duesseldorf)\b/giu, 'Düsseldorf'],
  [/\b(hanover|hannover)\b/giu, 'Hannover'],
  [/\b(wuerzburg|wurzburg)\b/giu, 'Würzburg'],
  [/\b(saarbrucken|saarbruecken)\b/giu, 'Saarbrücken'],
  [/\b(lubeck|luebeck)\b/giu, 'Lübeck'],
  [/\b(gottingen|goettingen)\b/giu, 'Göttingen'],
  [/\b(osnabruck|osnabrueck)\b/giu, 'Osnabrück'],
  [/\b(munster|muenster)\b/giu, 'Münster'],
  [/\b(tubingen|tuebingen)\b/giu, 'Tübingen'],
  [/\b(furth|fuerth)\b/giu, 'Fürth'],
];

const STATION_WORDS = [
  // "ga trung tâm", "ga chính", "nhà ga chính", "central station", "main station" -> Hbf
  [/(nhà\s+)?ga\s+(trung\s+tâm|trung\s+tam|chính|chinh|lớn|lon)/giu, 'Hbf'],
  [/\b(central|main)\s+station\b/giu, 'Hbf'],
  [/\bsân\s+bay\b|\bsan\s+bay\b|\bairport\b/giu, 'Flughafen'],
  [/^\s*(nhà\s+)?ga\s+/iu, ''],
];

/** Chuẩn hóa chuỗi người dùng gõ thành truy vấn tên ga tiếng Đức. */
export function toGermanQuery(input) {
  let q = String(input ?? '').trim().replace(/\s+/g, ' ');
  if (!q) return '';
  for (const [re, rep] of STATION_WORDS) q = q.replace(re, rep);
  for (const [re, rep] of CITY_ALIASES) q = q.replace(re, rep);
  // "Hbf München" -> "München Hbf" để khớp cách đặt tên ga ở Đức.
  const m = q.match(/^Hbf\s+(.+)$/i);
  if (m) q = `${m[1]} Hbf`;
  return q.replace(/\s+/g, ' ').trim();
}
