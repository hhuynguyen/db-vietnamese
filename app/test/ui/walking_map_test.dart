import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/core/walking_map.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/ui/screens/journey_detail_screen.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/walking_map_button.dart';

StopPoint _stop({
  String name = '',
  String? stopId,
  String? parentId,
  double? lat,
  double? lon,
}) => StopPoint(
  name: name,
  stopId: stopId,
  parentId: parentId,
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
  String? fromStopId,
  String? fromParentId,
  double? fromLat,
  double? fromLon,
  String toName = 'München Hbf',
  String? toParentId,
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
  from: _stop(name: fromName, stopId: fromStopId, parentId: fromParentId, lat: fromLat, lon: fromLon),
  to: _stop(name: toName, parentId: toParentId, lat: toLat, lon: toLon),
);

Widget _wrap(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  test('tạo link bản đồ đi bộ ưu tiên tọa độ cho Android và iOS, bỏ origin khi từ vị trí hiện tại', () {
    final dest = _stop(name: 'München Hbf', lat: 48.14016, lon: 11.553898);

    final androidUri = buildWalkingMapUri(dest, platform: TargetPlatform.android);
    expect(androidUri, isNotNull);
    expect(androidUri!.host, 'www.google.com');
    expect(androidUri.queryParameters['travelmode'], 'walking');
    expect(androidUri.queryParameters['destination'], '48.140160,11.553898');
    expect(androidUri.queryParameters.containsKey('origin'), isFalse);

    final iosUri = buildWalkingMapUri(dest, platform: TargetPlatform.iOS);
    expect(iosUri, isNotNull);
    expect(iosUri!.host, 'maps.apple.com');
    expect(iosUri.queryParameters['dirflg'], 'w');
    expect(iosUri.queryParameters['daddr'], '48.140160,11.553898');
    expect(iosUri.queryParameters.containsKey('saddr'), isFalse);

    final orig = _stop(name: 'Trạm A', lat: 48.10, lon: 11.50);
    final withOrig = buildWalkingMapUri(dest, origin: orig, platform: TargetPlatform.android);
    expect(withOrig!.queryParameters['origin'], '48.100000,11.500000');
  });

  test('fallback sang tên điểm đến khi thiếu tọa độ, trả null khi thiếu cả hai', () {
    final nameOnly = _stop(name: 'Bochum Hbf');
    final uri = buildWalkingMapUri(nameOnly, platform: TargetPlatform.android);
    expect(uri, isNotNull);
    expect(uri!.queryParameters['destination'], 'Bochum Hbf');

    expect(buildWalkingMapUri(_stop(name: '   '), platform: TargetPlatform.android), isNull);
    expect(buildWalkingMapUri(_stop(lat: 0, lon: 0), platform: TargetPlatform.android), isNull);
  });

  test('isSameStationWalk nhận diện đi bộ trong cùng nhà ga', () {
    expect(isSameStationWalk(_walkLeg(fromName: 'Münster Hbf', toName: 'Münster Hauptbahnhof')), isTrue);
    expect(
      isSameStationWalk(
        _walkLeg(
          fromName: 'Bad Oeynhausen Bahnhof/ZOB',
          fromStopId: 'de:1',
          toName: 'Bad Oeynhausen, Bf/ZOB',
          distanceM: 107,
        ),
      ),
      isTrue,
    );
    expect(
      isSameStationWalk(
        _walkLeg(
          fromName: 'Bad Oeynhausen',
          fromStopId: 'de:1',
          toName: 'Bad Oeynhausen, Bf/ZOB',
          distanceM: 107,
        ),
      ),
      isTrue,
    );
    expect(
      isSameStationWalk(
        _walkLeg(
          fromName: 'Bochum Hbf (Gleis 3)',
          fromParentId: 'de:05911:100',
          toName: 'Bochum Hbf U-Bahn',
          toParentId: 'de:05911:100',
        ),
      ),
      isTrue,
    );
    expect(isSameStationWalk(_walkLeg(fromName: 'Vị trí hiện tại', toName: 'Bochum Hbf')), isFalse);
    expect(isSameStationWalk(_walkLeg(fromName: 'Bochum Hbf', fromStopId: 'de:1', toName: 'Rathaus')), isFalse);
  });

  testWidgets('WalkRow hiện thông tin đi bộ từ vị trí hiện tại (không gắn origin ga), nút cao >= 56dp', (tester) async {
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
    expect(launched!.queryParameters.containsKey('origin'), isFalse);
    expect(launched!.queryParameters['destination'], '48.140160,11.553898');
  });

  testWidgets('WalkRow gắn origin khi đi bộ giữa hai trạm khác nhau và ẩn nút khi cùng nhà ga', (tester) async {
    Uri? launched;
    await tester.pumpWidget(
      _wrap(
        WalkRow(
          leg: _walkLeg(
            fromName: 'Bochum Hbf',
            fromStopId: 'de:1',
            fromLat: 51.4789,
            fromLon: 7.2233,
            toName: 'Rathaus Bochum',
            toLat: 51.4810,
            toLon: 7.2160,
          ),
          mapLauncher: (uri) async {
            launched = uri;
            return true;
          },
        ),
      ),
    );
    await tester.tap(find.text('Mở bản đồ đi bộ'));
    await tester.pumpAndSettle();
    expect(launched!.queryParameters['origin'], '51.478900,7.223300');
    expect(launched!.queryParameters['destination'], '51.481000,7.216000');

    await tester.pumpWidget(
      _wrap(
        WalkRow(
          leg: _walkLeg(
            fromName: 'Bad Oeynhausen Bahnhof/ZOB',
            fromStopId: 'de:1',
            toName: 'Bad Oeynhausen, Bf/ZOB',
            durationMin: 5,
            distanceM: 107,
          ),
        ),
      ),
    );
    expect(find.text('Mở bản đồ đi bộ'), findsNothing);
    expect(find.textContaining('sang cửa khác', findRichText: true), findsOneWidget);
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
        WalkingMapButton(destination: _stop()),
      ),
    );
    expect(find.text('Mở bản đồ đi bộ'), findsNothing);
    expect(find.text(missingWalkingDestinationMessage), findsOneWidget);
  });
}
