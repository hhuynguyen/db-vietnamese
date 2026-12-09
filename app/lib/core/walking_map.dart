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

/// Tạo đường dẫn mở ứng dụng bản đồ ngoài ở chế độ đi bộ (ưu tiên tọa độ, fallback sang tên điểm đến).
Uri? buildWalkingMapUri(StopPoint destination, {TargetPlatform? platform}) {
  if (!hasValidDestination(destination)) return null;
  final dest = hasValidCoordinates(destination)
      ? '${destination.lat!.toStringAsFixed(6)},${destination.lon!.toStringAsFixed(6)}'
      : destination.name.trim();
  final effectivePlatform = platform ?? defaultTargetPlatform;
  if (!kIsWeb && (effectivePlatform == TargetPlatform.iOS || effectivePlatform == TargetPlatform.macOS)) {
    return Uri.https('maps.apple.com', '/', {'daddr': dest, 'dirflg': 'w'});
  }
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': dest,
    'travelmode': 'walking',
  });
}

/// Mở ứng dụng bản đồ ngoài ở chế độ đi bộ; báo tiếng Việt an toàn nếu thiếu dữ liệu hoặc không mở được.
Future<void> openWalkingMap(
  BuildContext context,
  StopPoint destination, {
  MapUrlLauncher? launcher,
  TargetPlatform? platform,
}) async {
  final uri = buildWalkingMapUri(destination, platform: platform);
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
