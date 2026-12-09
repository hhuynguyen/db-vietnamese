import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/core/walking_map.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/ui/screens/journey_detail_screen.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';

StopPoint _stop({String name = '', double? lat, double? lon}) => StopPoint(
  name: name,
  lat: lat,
  lon: lon,
  time: const TimePoint(
    planned: null,
    actual: null,
    plannedText: '14:00',
    actualText: '14:00',
    delayMin: 0,
    realtime: false,
  ),
);

Leg _walkLeg({
  String fromName = 'Vị trí hiện tại',
  String toName = 'München Hbf',
  double? toLat = 48.14016,
  double? toLon = 11.553898,
  int durationMin = 7,
  int? distanceM = 450,
}) => Leg(
  kind: LegKind.walk,
  mode: 'WALK',
  modeLabel: 'Đi bộ',
  durationMin: durationMin,
  distanceM: distanceM,
  from: _stop(name: fromName),
  to: _stop(name: toName, lat: toLat, lon: toLon),
);

Widget _wrap(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  test('tạo link bản đồ đi bộ ưu tiên tọa độ cho Android và iOS', () {
    final dest = _stop(name: 'München Hbf', lat: 48.14016, lon: 11.553898);

    final androidUri = buildWalkingMapUri(dest, platform: TargetPlatform.android);
    expect(androidUri, isNotNull);
    expect(androidUri!.host, 'www.google.com');
    expect(androidUri.queryParameters['travelmode'], 'walking');
    expect(androidUri.queryParameters['destination'], '48.140160,11.553898');

    final iosUri = buildWalkingMapUri(dest, platform: TargetPlatform.iOS);
    expect(iosUri, isNotNull);
    expect(iosUri!.host, 'maps.apple.com');
    expect(iosUri.queryParameters['dirflg'], 'w');
    expect(iosUri.queryParameters['daddr'], '48.140160,11.553898');
  });

  test('fallback sang tên điểm đến khi thiếu tọa độ, trả null khi thiếu cả hai', () {
    final nameOnly = _stop(name: 'Bochum Hbf');
    final uri = buildWalkingMapUri(nameOnly, platform: TargetPlatform.android);
    expect(uri, isNotNull);
    expect(uri!.queryParameters['destination'], 'Bochum Hbf');

    expect(buildWalkingMapUri(_stop(name: '   '), platform: TargetPlatform.android), isNull);
    expect(buildWalkingMapUri(_stop(lat: 0, lon: 0), platform: TargetPlatform.android), isNull);
  });

  testWidgets('WalkRow hiện thông tin đi bộ, nút cao >= 56dp và mở link bản đồ đi bộ', (tester) async {
    Uri? launched;
    await tester.pumpWidget(
      _wrap(
        WalkRow(
          leg: _walkLeg(),
          mapLauncher: (uri) async {
            launched = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('7 phút', findRichText: true), findsWidgets);
    expect(find.textContaining('450 m', findRichText: true), findsOneWidget);
    expect(find.textContaining('München Hbf', findRichText: true), findsOneWidget);

    final btnFinder = find.text('Mở bản đồ đi bộ');
    expect(btnFinder, findsOneWidget);
    final btnBox = tester.getSize(find.ancestor(of: btnFinder, matching: find.byType(OutlinedButton)));
    expect(btnBox.height, greaterThanOrEqualTo(Touch.primary));

    await tester.tap(btnFinder);
    await tester.pumpAndSettle();
    expect(launched, isNotNull);
    expect(launched!.queryParameters['travelmode'] ?? launched!.queryParameters['dirflg'], isNotNull);
  });

  testWidgets('báo tiếng Việt bằng SnackBar khi thiết bị không mở được ứng dụng bản đồ', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WalkRow(
          leg: _walkLeg(),
          mapLauncher: (_) async => false,
        ),
      ),
    );
    await tester.tap(find.text('Mở bản đồ đi bộ'));
    await tester.pumpAndSettle();
    expect(find.text(mapLaunchFailedMessage), findsOneWidget);
  });

  testWidgets('hiện thông báo nhẹ khi thiếu tọa độ và tên điểm đến', (tester) async {
    await tester.pumpWidget(
      _wrap(
        WalkRow(
          leg: _walkLeg(toName: '', toLat: null, toLon: null),
        ),
      ),
    );
    expect(find.text('Mở bản đồ đi bộ'), findsNothing);
    expect(find.text(missingWalkingDestinationMessage), findsOneWidget);
  });
}
