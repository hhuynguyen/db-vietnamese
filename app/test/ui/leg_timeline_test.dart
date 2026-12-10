import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/domain/models/station.dart';
import 'package:tau_duc/domain/vi_text.dart';
import 'package:tau_duc/ui/navigation.dart';
import 'package:tau_duc/ui/screens/journey_detail_screen.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/journey_card.dart';
import 'package:tau_duc/ui/widgets/journey_charts.dart';
import 'package:tau_duc/ui/widgets/leg_timeline.dart';
import 'package:tau_duc/ui/widgets/timeline.dart';

import '../support/fakes.dart';

TimePoint _tp(String hhmm) => TimePoint(
      planned: DateTime.utc(2026, 12, 9, 10, 0),
      actual: DateTime.utc(2026, 12, 9, 10, 0),
      plannedText: hhmm,
      actualText: hhmm,
      delayMin: 0,
      realtime: true,
    );

Leg _longLeg() {
  final stops = [
    for (var i = 1; i <= 12; i++)
      StopPoint(name: 'Trạm trung gian số $i (Bahnhof $i)', time: _tp('10:${(i * 4).toString().padLeft(2, '0')}')),
  ];
  return Leg(
    kind: LegKind.transit,
    mode: 'REGIONAL',
    modeLabel: 'Tàu vùng',
    durationMin: 98,
    line: 'RE1',
    headsign: 'Magdeburg Hbf',
    from: StopPoint(name: 'S Charlottenburg Bhf', time: _tp('10:05'), track: '3'),
    to: StopPoint(name: 'Magdeburg Hbf', time: _tp('11:43'), track: '7'),
    stops: stops,
    alerts: const ['Bauarbeiten zwischen Potsdam Hbf und Brandenburg Hbf: bitte Aushänge beachten.'],
  );
}

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    theme: buildAppTheme(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 14, 12),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('compactDurationText định dạng gọn cho cột thời lượng dòng thời gian', () {
    expect(compactDurationText(38), '38 phút');
    expect(compactDurationText(60), '1 giờ');
    expect(compactDurationText(98), '1g 38p');
    expect(compactDurationText(125), '2g 5p');
  });

  testWidgets('LegTimeline căn gọn thời lượng trong khung Card trên màn hình hẹp 360dp', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(LegTimeline(leg: _longLeg())));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1g 38p'), findsOneWidget);

    final cardRect = tester.getRect(find.byType(Card));
    final durationRect = tester.getRect(find.text('1g 38p'));
    final badgeRect = tester.getRect(find.byType(LineBadge));
    final bodyRowFinder = find.byType(TimelineRow).at(1);
    final bodyRowRect = tester.getRect(bodyRowFinder);

    expect(durationRect.left, greaterThanOrEqualTo(cardRect.left + 12 - 0.1));
    expect(durationRect.right, lessThan(badgeRect.left));
    expect((durationRect.center.dy - bodyRowRect.center.dy).abs(), lessThanOrEqualTo(16.0));
  });

  testWidgets('LegTimeline không tràn viền với cỡ chữ lớn A++ (x1.5) trên màn hình 360dp', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(LegTimeline(leg: _longLeg()), textScale: 1.5));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1g 38p'), findsOneWidget);

    final cardRect = tester.getRect(find.byType(Card));
    final durationRect = tester.getRect(find.text('1g 38p'));
    final badgeRect = tester.getRect(find.byType(LineBadge));

    expect(durationRect.left, greaterThanOrEqualTo(cardRect.left + 12 - 0.1));
    expect(durationRect.right, lessThan(badgeRect.left));
  });

  group('LegProgress.compute', () {
    TimePoint tpAt(DateTime? actual, {DateTime? planned, int delayMin = 0}) => TimePoint(
          planned: planned ?? actual,
          actual: actual,
          plannedText: '10:00',
          actualText: '10:00',
          delayMin: delayMin,
          realtime: actual != null,
        );

    Leg legWithTimes({
      required TimePoint dep,
      required TimePoint arr,
      bool cancelled = false,
      List<StopPoint> stops = const [],
    }) =>
        Leg(
          kind: LegKind.transit,
          mode: 'REGIONAL',
          modeLabel: 'Tàu vùng',
          durationMin: 60,
          line: 'RE9',
          from: StopPoint(name: 'Ga A', time: dep),
          to: StopPoint(name: 'Ga B', time: arr),
          cancelled: cancelled,
          stops: stops,
        );

    test('trả về upcoming, inProgress (tỷ lệ chính xác), completed và cancelled', () {
      final dep = DateTime.utc(2026, 12, 9, 10, 0);
      final arr = DateTime.utc(2026, 12, 9, 11, 0);
      final leg = legWithTimes(dep: tpAt(dep), arr: tpAt(arr));

      expect(LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 9, 45)).phase, LegProgressPhase.upcoming);
      expect(LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 9, 45)).fraction, 0.0);

      final mid = LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 10, 30));
      expect(mid.phase, LegProgressPhase.inProgress);
      expect(mid.fraction, closeTo(0.5, 0.001));

      final done = LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 11, 0));
      expect(done.phase, LegProgressPhase.completed);
      expect(done.fraction, 1.0);

      final cancelledLeg = legWithTimes(dep: tpAt(dep), arr: tpAt(arr), cancelled: true);
      expect(LegProgress.compute(cancelledLeg, DateTime.utc(2026, 12, 9, 10, 30)).phase, LegProgressPhase.upcoming);
    });

    test('ưu tiên giờ actual (trễ giờ) và fallback về planned khi actual null', () {
      final depPlanned = DateTime.utc(2026, 12, 9, 10, 0);
      final depActual = DateTime.utc(2026, 12, 9, 10, 20);
      final arrPlanned = DateTime.utc(2026, 12, 9, 11, 0);
      final leg = legWithTimes(
        dep: tpAt(depActual, planned: depPlanned, delayMin: 20),
        arr: tpAt(null, planned: arrPlanned),
      );

      // Lúc 10:10 chưa tới giờ xuất phát thực tế (10:20) -> vẫn upcoming
      expect(LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 10, 10)).phase, LegProgressPhase.upcoming);
      // Lúc 10:40 là đúng giữa 10:20 -> 11:00 (0.5)
      final p = LegProgress.compute(leg, DateTime.utc(2026, 12, 9, 10, 40));
      expect(p.phase, LegProgressPhase.inProgress);
      expect(p.fraction, closeTo(0.5, 0.001));
    });
  });

  group('LegTimeline tiến trình thực tế & thanh chấm tròn đổi tàu', () {
    TimePoint tpUtc(int hour, int min) {
      final dt = DateTime.utc(2026, 12, 9, hour, min);
      final txt = '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
      return TimePoint(planned: dt, actual: dt, plannedText: txt, actualText: txt, delayMin: 0, realtime: true);
    }

    Leg sampleLeg() => Leg(
          kind: LegKind.transit,
          mode: 'REGIONAL',
          modeLabel: 'Tàu vùng',
          durationMin: 60,
          line: 'MEX16',
          from: StopPoint(name: 'Stuttgart Hbf', time: tpUtc(10, 0), track: '4'),
          to: StopPoint(name: 'Ulm Hbf', time: tpUtc(11, 0), track: '2'),
          stops: [
            StopPoint(name: 'Esslingen (Neckar)', time: tpUtc(10, 15)),
            StopPoint(name: 'Göppingen', time: tpUtc(10, 40)),
          ],
        );

    testWidgets('hiện chấm live khi đang chạy và ẩn khi sắp tới / đã hoàn thành', (tester) async {
      final leg = sampleLeg();

      // Đang chạy (10:25)
      await tester.pumpWidget(
        _wrap(LegTimeline(leg: leg, now: DateTime.utc(2026, 12, 9, 10, 25))),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('timeline-live-dot')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Sắp tới (09:50)
      await tester.pumpWidget(
        _wrap(LegTimeline(leg: leg, now: DateTime.utc(2026, 12, 9, 9, 50))),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timeline-live-dot')), findsNothing);

      // Đã hoàn thành (11:10)
      await tester.pumpWidget(
        _wrap(LegTimeline(leg: leg, now: DateTime.utc(2026, 12, 9, 11, 10))),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('timeline-live-dot')), findsNothing);
    });

    testWidgets('mở trạm dừng ở giữa khi đang chạy đánh dấu Trạm kế tiếp và giữ chấm live', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(
        _wrap(LegTimeline(leg: sampleLeg(), now: DateTime.utc(2026, 12, 9, 10, 25))),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xem 2 trạm dừng ở giữa'));
      await tester.pumpAndSettle();

      // 10:25 nằm giữa Esslingen (10:15) và Göppingen (10:40) -> Göppingen là trạm kế tiếp
      expect(find.text('Trạm kế tiếp'), findsOneWidget);
      expect(find.byKey(const Key('timeline-live-dot')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('đoạn nối chấm tròn đổi tàu (dashed: true) căn giữa sạch sẽ ở nhiều độ cao', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              TimelineRow(
                dashed: true,
                topColor: Color(0xFF6B7280),
                bottomColor: Color(0xFF6B7280),
                content: SizedBox(height: 18, child: Text('Đổi tàu 12 phút')),
              ),
              TimelineRow(
                dashed: true,
                topColor: Color(0xFF6B7280),
                bottomColor: Color(0xFF6B7280),
                content: SizedBox(height: 96, child: Text('Cảnh báo chuyển tàu gấp dài hơn')),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Độ đông dự kiến, khối chuyển tàu căn giữa, nút reload & chuyến sớm hơn', () {
    TimePoint tpIso(DateTime utc) {
      final local = utc.add(const Duration(hours: 1));
      final txt = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
      return TimePoint(planned: utc, actual: utc, plannedText: txt, actualText: txt, delayMin: 0, realtime: true);
    }

    test('estimateLegOccupancy ưu tiên dữ liệu API và ước lượng hợp lý theo khung giờ', () {
      // Thứ 6 16:30 giờ Berlin (15:30 UTC) trên ICE -> rất đông
      final fridayPeakIce = Leg(
        kind: LegKind.transit,
        mode: 'HIGHSPEED_RAIL',
        modeLabel: 'Tàu cao tốc',
        durationMin: 60,
        line: 'ICE 504',
        from: StopPoint(name: 'München Hbf', time: tpIso(DateTime.utc(2026, 12, 11, 15, 30))),
        to: StopPoint(name: 'Nürnberg Hbf', time: tpIso(DateTime.utc(2026, 12, 11, 16, 30))),
      );
      expect(estimateLegOccupancy(fridayPeakIce), OccupancyLevel.veryHigh);

      // 23:00 giờ Berlin (22:00 UTC) -> ít khách
      final lateNight = fridayPeakIce.copyWith(
        from: StopPoint(name: 'München Hbf', time: tpIso(DateTime.utc(2026, 12, 11, 22, 0))),
      );
      expect(estimateLegOccupancy(lateNight), OccupancyLevel.low);

      // Dữ liệu API rõ ràng -> ưu tiên API
      final explicitLow = Leg.fromJson({
        'kind': 'transit',
        'mode': 'HIGHSPEED_RAIL',
        'modeLabel': 'Tàu cao tốc',
        'durationMin': 60,
        'line': 'ICE 504',
        'occupancy': 'low',
        'from': {'name': 'München Hbf', 'time': {'planned': '2026-12-11T15:30:00Z', 'actual': '2026-12-11T15:30:00Z'}},
        'to': {'name': 'Nürnberg Hbf', 'time': {'planned': '2026-12-11T16:30:00Z', 'actual': '2026-12-11T16:30:00Z'}},
      });
      expect(estimateLegOccupancy(explicitLow), OccupancyLevel.low);
    });

    testWidgets('JourneyDetailScreen bỏ TransferSafetyBar, căn giữa thời gian chuyển và reload làm mới dữ liệu', (
      tester,
    ) async {
      final repo = FakeRepo();
      final settings = await makeSettings();
      final j = Journey(
        id: 'j-transfer',
        departure: tpIso(DateTime.utc(2026, 12, 9, 9, 0)),
        arrival: tpIso(DateTime.utc(2026, 12, 9, 10, 30)),
        durationMin: 90,
        transfersCount: 1,
        status: JourneyStatus.onTime,
        hasRealtime: true,
        trackChanged: false,
        tightTransfer: false,
        transfers: const [
          Transfer(
            station: 'Köln Hbf',
            minutes: 12,
            plannedMinutes: 12,
            tight: false,
            missed: false,
          ),
        ],
        legs: [
          Leg(
            kind: LegKind.transit,
            mode: 'REGIONAL_RAIL',
            modeLabel: 'Tàu vùng',
            durationMin: 40,
            line: 'RE5',
            from: StopPoint(name: 'Bonn Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 9, 0))),
            to: StopPoint(name: 'Köln Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 9, 40))),
          ),
          Leg(
            kind: LegKind.walk,
            mode: 'WALK',
            modeLabel: 'Đi bộ',
            durationMin: 5,
            from: StopPoint(name: 'Köln Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 9, 40))),
            to: StopPoint(name: 'Köln Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 9, 45))),
          ),
          Leg(
            kind: LegKind.transit,
            mode: 'REGIONAL_RAIL',
            modeLabel: 'Tàu vùng',
            durationMin: 38,
            line: 'RE1',
            from: StopPoint(name: 'Köln Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 9, 52))),
            to: StopPoint(name: 'Düsseldorf Hbf', time: tpIso(DateTime.utc(2026, 12, 9, 10, 30))),
          ),
        ],
        lines: const ['RE5', 'RE1'],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: JourneyDetailScreen(
            journey: j,
            from: const Station(name: 'Bonn Hbf', id: 'bonn'),
            to: const Station(name: 'Düsseldorf Hbf', id: 'dus'),
            nav: AppNavigator(repo: repo, settings: settings),
            now: DateTime.utc(2026, 12, 9, 8, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Đã bỏ thanh ngang độ thoải mái khi chuyển tàu
      expect(find.byType(TransferSafetyBar), findsNothing);
      expect(find.text('Thoải mái'), findsNothing);
      // Hiển thị nhãn độ đông dự kiến
      expect(find.byType(OccupancyBadge), findsWidgets);

      // Thời gian chuyển tiếp "5 phút" căn giữa theo chiều dọc trong khối nối
      final transferTextFinder = find.text('Đổi tàu (Umstieg) – có 12 phút');
      await tester.scrollUntilVisible(transferTextFinder, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();

      final timeFinder = find.text('5 phút').first;
      final timeRect = tester.getRect(timeFinder);
      final walkRect = tester.getRect(find.textContaining('Đi bộ 5 phút'));
      final transferRect = tester.getRect(transferTextFinder);
      final blockCenterY = (walkRect.top + transferRect.bottom) / 2;
      expect((timeRect.center.dy - blockCenterY).abs(), lessThanOrEqualTo(6.0));

      // Bấm nút reload trên SubAppBar gọi forceRefresh: true
      await tester.tap(find.byKey(const Key('detail-reload-button')));
      await tester.pumpAndSettle();
      expect(repo.journeyCalls, 1);
      expect(repo.lastForceRefresh, isTrue);
    });

    testWidgets('HomeScreen hỗ trợ nút reload trên AppHeader và Xem các chuyến sớm hơn', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final repo = FakeRepo();
      final settings = await makeSettings();
      await tester.pumpWidget(TauDucApp(repo: repo, settings: settings, tickets: makeTickets()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bấm để chọn ga').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('München Hbf').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bấm để chọn ga'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Frankfurt');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Frankfurt (Main) Flughafen Fernbahnhof').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('TÌM CHUYẾN TÀU'));
      await tester.pumpAndSettle();

      // Cuộn xuống tới thẻ chuyến đầu tiên để kiểm tra độ đông dự kiến
      final searchScrollable = find
          .descendant(of: find.byKey(const Key('search-list')), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
        find.byType(JourneyCard).first,
        200,
        scrollable: searchScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byType(OccupancyBadge), findsWidgets);

      // Cuộn lại tới nút "Xem các chuyến sớm hơn" và thử lùi chuyến
      await tester.scrollUntilVisible(
        find.byKey(const Key('load-earlier-button')),
        -200,
        scrollable: searchScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('load-earlier-button')), findsOneWidget);
      expect(find.byKey(const Key('home-reload-button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('load-earlier-button')));
      await tester.pumpAndSettle();
      expect(repo.journeyCalls, 2);
      expect(repo.lastTime != null || repo.lastCursor != null, isTrue);

      // Bấm nút reload ở AppHeader gọi forceRefresh: true
      await tester.tap(find.byKey(const Key('home-reload-button')));
      await tester.pumpAndSettle();
      expect(repo.journeyCalls, 3);
      expect(repo.lastForceRefresh, isTrue);
    });
  });
}
