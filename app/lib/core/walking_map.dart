import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/models/journey.dart';

typedef MapUrlLauncher = Future<bool> Function(Uri uri);

const missingWalkingDestinationMessage = 'Chưa có đủ tọa độ hoặc tên điểm đến để mở bản đồ đi bộ.';
const mapLaunchFailedMessage =
    'Không mở được ứng dụng bản đồ trên điện thoại. Bác/Cô/Chú vui lòng kiểm tra lại ứng dụng bản đồ.';

bool hasValidCoordinates(StopPoint p) {
  final lat = p.lat;
  final lon = p.lon;
  if (lat == null || lon == null || !lat.isFinite || !lon.isFinite) return false;
  if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return false;
  return !(lat == 0 && lon == 0);
}

bool hasValidDestination(StopPoint p) => hasValidCoordinates(p) || p.name.trim().isNotEmpty;

String _normalizeStationName(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[,/\-()]+'), ' ')
    .replaceAll(RegExp(r'\bhauptbahnhof\b'), 'hbf')
    .replaceAll(RegExp(r'\bbahnhof\b'), 'bf')
    .replaceAll(RegExp(r'\bbusbahnhof\b'), 'zob')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _coreStationName(String s) => _normalizeStationName(s)
    .replaceAll(RegExp(r'\b(hbf|bf|zob|tief|oben)\b'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Trả về true nếu điểm xuất phát của chặng đi bộ là vị trí hiện tại (GPS).
bool isWalkFromCurrentLocation(Leg leg) =>
    leg.from.name.trim() == 'Vị trí hiện tại' || (leg.from.stopId == null && leg.from.parentId == null);

/// Trả về true nếu chặng đi bộ chỉ là di chuyển trong cùng một nhà ga (vd: sang cửa khác).
bool isSameStationWalk(Leg leg) {
  final toName = leg.to.name.trim();
  if (toName.isEmpty) return true;
  if (leg.from.parentId != null &&
      leg.from.parentId!.isNotEmpty &&
      leg.from.parentId == leg.to.parentId) {
    return true;
  }
  if (_normalizeStationName(leg.from.name) == _normalizeStationName(toName)) return true;
  if (!isWalkFromCurrentLocation(leg) && (leg.distanceM == null || leg.distanceM! <= 200)) {
    final cFrom = _coreStationName(leg.from.name);
    final cTo = _coreStationName(toName);
    if (cFrom.isNotEmpty && cFrom == cTo) return true;
  }
  return false;
}

String _formatEndpoint(StopPoint p) =>
    hasValidCoordinates(p) ? '${p.lat!.toStringAsFixed(6)},${p.lon!.toStringAsFixed(6)}' : p.name.trim();

/// Tạo đường dẫn mở ứng dụng bản đồ ngoài ở chế độ đi bộ (ưu tiên tọa độ, fallback sang tên điểm đến).
/// Nếu [origin] là null (vd đi từ vị trí hiện tại), bản đồ sẽ tự lấy GPS hiện tại làm điểm xuất phát.
Uri? buildWalkingMapUri(StopPoint destination, {StopPoint? origin, TargetPlatform? platform}) {
  if (!hasValidDestination(destination)) return null;
  final dest = _formatEndpoint(destination);
  final orig = origin != null && hasValidDestination(origin) ? _formatEndpoint(origin) : null;
  final effectivePlatform = platform ?? defaultTargetPlatform;
  if (!kIsWeb && (effectivePlatform == TargetPlatform.iOS || effectivePlatform == TargetPlatform.macOS)) {
    return Uri.https('maps.apple.com', '/', {
      'saddr': ?orig,
      'daddr': dest,
      'dirflg': 'w',
    });
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'origin': ?orig,
    'destination': dest,
    'travelmode': 'walking',
  });
}

/// Mở ứng dụng bản đồ ngoài ở chế độ đi bộ; báo tiếng Việt an toàn nếu thiếu dữ liệu hoặc không mở được.
Future<void> openWalkingMap(
  BuildContext context,
  StopPoint destination, {
  StopPoint? origin,
  MapUrlLauncher? launcher,
  TargetPlatform? platform,
}) async {
  final uri = buildWalkingMapUri(destination, origin: origin, platform: platform);
  if (uri == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(missingWalkingDestinationMessage)));
    }
    return;
  }
  var ok = false;
  try {
    final open = launcher ?? (u) => launchUrl(u, mode: LaunchMode.externalApplication);
    ok = await open(uri);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(mapLaunchFailedMessage)));
  }
}
