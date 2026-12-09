import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/core/app_info.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/android_apk_button.dart';
import 'package:tau_duc/ui/widgets/app_header.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('mặc định không hiển thị trên app điện thoại (non-web)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: AndroidApkDownloadButton()),
      ),
    );
    expect(find.text('Tải app Android (.apk)'), findsNothing);
  });

  testWidgets('hiển thị trên web, mở đúng link APK và không tràn ở 360px cỡ chữ 1.3x', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Uri? launchedUri;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: Center(
              child: AndroidApkDownloadButton(
                visible: true,
                launcher: (uri) async {
                  launchedUri = uri;
                  return true;
                },
              ),
            ),
          ),
        ),
      ),
    );

    final btn = find.text('Tải app Android (.apk)');
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(launchedUri, Uri.parse(AppInfo.androidApkUrl));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hiển thị mục tải app Android (.apk) bên trong Menu khi bật showApkDownload', (tester) async {
    final settings = await makeSettings();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: AppHeader(settings: settings, onInfo: () {}, showApkDownload: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Tải app Android (.apk)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
