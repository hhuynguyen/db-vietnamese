import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/models/station.dart';

/// Việc người dùng có thể làm để sửa lỗi vị trí (hiện thành nút lớn dưới thông báo).
enum LocationFix { none, openLocationSettings, openAppSettings }

/// Lỗi vị trí kèm thông báo tiếng Việt dễ hiểu.
class LocationException implements Exception {
  const LocationException(this.message, {this.fix = LocationFix.none});
  final String message;
  final LocationFix fix;

  @override
  String toString() => message;
}

const locationServiceOffMessage =
    'Định vị (Vị trí/GPS) trên điện thoại đang tắt. Bác/Cô/Chú hãy bật Vị trí rồi bấm lại nút "Dùng vị trí hiện tại".';
const locationDeniedMessage =
    'BahnVN chưa được phép xem vị trí. Bác/Cô/Chú hãy bấm lại nút "Dùng vị trí hiện tại" và chọn "Cho phép".';
const locationDeniedForeverMessage =
    'BahnVN đang bị chặn xem vị trí. Bác/Cô/Chú hãy mở Cài đặt của ứng dụng, chọn Quyền → Vị trí → Cho phép.';
const locationDeniedWebMessage =
    'Trình duyệt đang chặn xem vị trí. Bác/Cô/Chú hãy bấm biểu tượng ổ khóa cạnh địa chỉ trang, '
    'chọn Vị trí → Cho phép, rồi bấm lại nút "Dùng vị trí hiện tại".';
const locationTimeoutMessage = 'Chưa xác định được vị trí. Bác/Cô/Chú hãy ra gần cửa sổ hoặc ngoài trời rồi thử lại.';
const locationOutsideMessage =
    'Vị trí hiện tại nằm ngoài nước Đức nên chưa tìm được chuyến tàu. Bác/Cô/Chú vui lòng chọn ga đi bằng tên.';

/// Vùng nước Đức (nới rộng để gồm các ga sát biên giới như Basel, Salzburg).
bool isNearGermany(double lat, double lon) => lat >= 45.5 && lat <= 56.0 && lon >= 4.5 && lon <= 17.5;

/// Lấy vị trí hiện tại làm điểm đi. Tách giao diện để kiểm thử không cần GPS.
abstract class LocationService {
  Future<Station> currentStation();

  /// Mở màn cài đặt tương ứng [fix]; trả false nếu điện thoại không mở được.
  Future<bool> openSettings(LocationFix fix);
}

/// Cài đặt bằng gói geolocator (Android, iOS, web).
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({this.timeLimit = const Duration(seconds: 20)});

  final Duration timeLimit;

  @override
  Future<Station> currentStation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(locationServiceOffMessage, fix: LocationFix.openLocationSettings);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) throw const LocationException(locationDeniedMessage);
    if (permission == LocationPermission.deniedForever) {
      throw kIsWeb
          ? const LocationException(locationDeniedWebMessage)
          : const LocationException(locationDeniedForeverMessage, fix: LocationFix.openAppSettings);
    }

    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeLimit),
      );
    } on TimeoutException {
      // Trong nhà khó bắt GPS: dùng vị trí gần nhất điện thoại còn nhớ.
      if (!kIsWeb) pos = await Geolocator.getLastKnownPosition();
    } on PermissionDeniedException {
      throw const LocationException(kIsWeb ? locationDeniedWebMessage : locationDeniedMessage);
    } on LocationServiceDisabledException {
      throw const LocationException(locationServiceOffMessage, fix: LocationFix.openLocationSettings);
    }
    if (pos == null) throw const LocationException(locationTimeoutMessage);
    return Station.myLocation(pos.latitude, pos.longitude);
  }

  @override
  Future<bool> openSettings(LocationFix fix) => switch (fix) {
    LocationFix.openLocationSettings => Geolocator.openLocationSettings(),
    LocationFix.openAppSettings => Geolocator.openAppSettings(),
    LocationFix.none => Future.value(false),
  };
}
