/// Thông tin ứng dụng dùng chung (tên, phiên bản, nguồn dữ liệu).
abstract final class AppInfo {
  static const name = 'BahnVN';
  static const version = '1.0.0';

  /// Link kho mã nguồn công khai. Đổi khi build: `--dart-define=APP_SOURCE_URL=https://github.com/<tai-khoan>/<kho>`
  static const sourceUrl = String.fromEnvironment(
    'APP_SOURCE_URL',
    defaultValue: 'https://github.com/hhuynguyen/db-vietnamese',
  );

  /// Link tải trực tiếp file APK Android (đổi khi build: `--dart-define=ANDROID_APK_URL=...`).
  static const androidApkUrl = String.fromEnvironment(
    'ANDROID_APK_URL',
    defaultValue: 'https://github.com/hhuynguyen/db-vietnamese/releases/latest/download/BahnVN-android.apk',
  );

  static const userAgent = 'BahnVN/$version ($sourceUrl)';

  static const transitousSourcesUrl = 'https://transitous.org/sources/';
  static const transitousUrl = 'https://transitous.org';
  static const osmCopyrightUrl = 'https://www.openstreetmap.org/copyright';
  static const dbApiPortalUrl = 'https://developers.deutschebahn.com';

  static const osmNotice = 'Dữ liệu bản đồ & đường đi bộ © OpenStreetMap contributors';
  static const disclaimer =
      'Vui lòng luôn quan sát biển báo điện tử và loa thông báo thực tế tại nhà ga trước khi lên tàu.';
}
