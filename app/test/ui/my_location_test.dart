import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/data/api/proxy_api_client.dart';
import 'package:tau_duc/data/location/location_service.dart';
import 'package:tau_duc/data/repositories/journey_repository.dart';
import 'package:tau_duc/domain/models/station.dart';
import 'package:tau_duc/state/settings_controller.dart';

import '../support/fakes.dart';

/// Danh sách dựng lười: ở chữ rất lớn, phần tử có thể chưa được dựng nên phải cuộn tới trước.
Future<void> _tap(WidgetTester tester, Finder f) async {
  for (var i = 0; i < 30 && f.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  FakeRepo repo,
  FakeLocationService gps, {
  Size size = const Size(390, 844),
  FontLevel level = FontLevel.normal,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final settings = await makeSettings({'font_level': level.index});
  await tester.pumpWidget(TauDucApp(repo: repo, settings: settings, tickets: makeTickets(), location: gps));
  await tester.pumpAndSettle();
}

final _button = find.byKey(const Key('use-my-location'));

void main() {
  testWidgets('bấm "Dùng vị trí hiện tại" đặt vị trí làm ga đi và tìm được chuyến', (tester) async {
    final repo = FakeRepo();
    final gps = FakeLocationService();
    await _open(tester, repo, gps);

    expect(find.text('Dùng vị trí hiện tại'), findsOneWidget);
    await _tap(tester, _button);
    expect(gps.calls, 1);
    expect(find.text(Station.myLocationName), findsOneWidget);
    expect(find.text('Đang dùng vị trí hiện tại (bấm để cập nhật)'), findsOneWidget);

    await _tap(tester, find.text('Bấm để chọn ga'));
    await tester.enterText(find.byType(TextField), 'Köln Hbf');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Köln Hbf').last);
    final searchesBefore = repo.stationSearches;
    await _tap(tester, find.text('TÌM CHUYẾN TÀU'));

    expect(repo.journeyCalls, 1);
    expect(repo.lastFrom?.isMyLocation, isTrue);
    expect(repo.lastFrom?.lat, 51.4785); // làm tròn 4 chữ số
    expect(repo.lastFrom?.lon, 7.2235);
    expect(repo.stationSearches, searchesBefore, reason: 'không tra lại mã ga cho vị trí GPS');
    expect(find.text('2 chuyến phù hợp'), findsOneWidget);
  });

  testWidgets('bị chặn quyền vị trí: báo tiếng Việt và mở được cài đặt ứng dụng', (tester) async {
    final gps = FakeLocationService(
      error: const LocationException(locationDeniedForeverMessage, fix: LocationFix.openAppSettings),
    );
    await _open(tester, FakeRepo(), gps);

    await _tap(tester, _button);
    expect(find.text(locationDeniedForeverMessage), findsOneWidget);
    expect(find.text('Bấm để chọn ga'), findsNWidgets(2), reason: 'ga đi vẫn chưa chọn');

    await _tap(tester, find.text('Mở cài đặt ứng dụng'));
    expect(gps.opened, [LocationFix.openAppSettings]);

    // Cho phép rồi bấm lại: thông báo lỗi biến mất.
    gps.error = null;
    await _tap(tester, _button);
    expect(find.text(locationDeniedForeverMessage), findsNothing);
    expect(find.text(Station.myLocationName), findsOneWidget);
  });

  testWidgets('đang ở ngoài nước Đức: không đặt làm ga đi', (tester) async {
    final gps = FakeLocationService(lat: 21.0285, lon: 105.8542); // Hà Nội
    await _open(tester, FakeRepo(), gps);
    await _tap(tester, _button);
    expect(find.text(locationOutsideMessage), findsOneWidget);
    expect(find.text(Station.myLocationName), findsNothing);
  });

  testWidgets('A++ trên màn hình nhỏ: nút và thông báo lỗi không tràn chữ', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final gps = FakeLocationService(
      error: const LocationException(locationServiceOffMessage, fix: LocationFix.openLocationSettings),
    );
    await _open(tester, FakeRepo(), gps, size: const Size(360, 760), level: FontLevel.extraLarge);
    await _tap(tester, _button);
    expect(find.text('Mở cài đặt Vị trí'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('vị trí hiện tại không được lưu vào ga quen thuộc hay ga gần đây', () async {
    final settings = await makeSettings();
    final here = Station.myLocation(51.48, 7.22);
    await settings.rememberRecent(here);
    await settings.toggleFavorite(here);
    expect(settings.recent, isEmpty);
    expect(settings.favorites, isEmpty);
  });

  test('gửi proxy tọa độ + tên hiển thị, không gửi mã ga', () async {
    late Uri called;
    final client = MockClient((req) async {
      called = req.url;
      return http.Response(jsonEncode(loadFixture()), 200, headers: {'content-type': 'application/json'});
    });
    final repo = ProxyJourneyRepository(ProxyApiClient(client: client, baseUrl: 'http://proxy.test'));
    await repo.findJourneys(
      from: Station.myLocation(51.478456, 7.223512),
      to: const Station(name: 'Köln Hbf', id: 'koeln'),
    );
    final q = called.queryParameters;
    expect(q['fromLat'], '51.4785');
    expect(q['fromLon'], '7.2235');
    expect(q['fromName'], Station.myLocationName);
    expect(q.containsKey('from'), isFalse);
    expect(q.containsKey('toName'), isFalse);
  });
}
