import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/journey_charts.dart';

Journey _makeJourney({
  required String id,
  required int hour,
  required int minute,
  required int durationMin,
  required int transfersCount,
  JourneyStatus status = JourneyStatus.onTime,
  bool tightTransfer = false,
}) {
  final dep = DateTime(2026, 12, 9, hour, minute);
  final arr = dep.add(Duration(minutes: durationMin));
  String fmt(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  return Journey(
    id: id,
    departure: TimePoint(
      planned: dep,
      actual: dep,
      plannedText: fmt(dep),
      actualText: fmt(dep),
      delayMin: 0,
      realtime: true,
    ),
    arrival: TimePoint(
      planned: arr,
      actual: arr,
      plannedText: fmt(arr),
      actualText: fmt(arr),
      delayMin: 0,
      realtime: true,
    ),
    durationMin: durationMin,
    transfersCount: transfersCount,
    status: status,
    hasRealtime: true,
    trackChanged: false,
    tightTransfer: tightTransfer,
    transfers: const [],
    legs: [
      Leg(
        kind: LegKind.transit,
        mode: 'REGIONAL_RAIL',
        modeLabel: 'Tàu vùng',
        durationMin: durationMin,
        line: 'RE5',
        from: StopPoint(
          name: 'Ga A',
          time: TimePoint(
            planned: dep,
            actual: dep,
            plannedText: fmt(dep),
            actualText: fmt(dep),
            delayMin: 0,
            realtime: true,
          ),
        ),
        to: StopPoint(
          name: 'Ga B',
          time: TimePoint(
            planned: arr,
            actual: arr,
            plannedText: fmt(arr),
            actualText: fmt(arr),
            delayMin: 0,
            realtime: true,
          ),
        ),
      ),
    ],
    lines: const ['RE5'],
  );
}

List<Journey> _sample18Journeys() {
  // 18 chuyến từ 06:00 đến 23:00 với thời lượng & số lần đổi khác nhau.
  final specs = [
    (id: 'j01', h: 6, m: 0, dur: 180, tr: 1),
    (id: 'j02', h: 6, m: 30, dur: 420, tr: 5),
    (id: 'j03', h: 7, m: 0, dur: 150, tr: 0), // nhanh, đi thẳng, sớm
    (id: 'j04', h: 7, m: 30, dur: 380, tr: 4),
    (id: 'j05', h: 8, m: 0, dur: 165, tr: 1), // tốt
    (id: 'j06', h: 8, m: 30, dur: 400, tr: 5),
    (id: 'j07', h: 9, m: 0, dur: 140, tr: 0), // nhanh nhất & đi thẳng
    (id: 'j08', h: 9, m: 30, dur: 460, tr: 6),
    (id: 'j09', h: 10, m: 0, dur: 170, tr: 1), // tốt
    (id: 'j10', h: 11, m: 0, dur: 390, tr: 4),
    (id: 'j11', h: 12, m: 0, dur: 410, tr: 5),
    (id: 'j12', h: 13, m: 0, dur: 360, tr: 3),
    (id: 'j13', h: 14, m: 0, dur: 370, tr: 4),
    (id: 'j14', h: 15, m: 0, dur: 395, tr: 4),
    (id: 'j15', h: 16, m: 0, dur: 430, tr: 5),
    (id: 'j16', h: 17, m: 0, dur: 450, tr: 6),
    (id: 'j17', h: 18, m: 0, dur: 440, tr: 5),
    (id: 'j18', h: 19, m: 0, dur: 135, tr: 0), // dù rất nhanh nhưng muộn hơn, test vẫn cân bằng
  ];

  return [
    for (var i = 0; i < specs.length; i++)
      _makeJourney(
        id: specs[i].id,
        hour: specs[i].h,
        minute: specs[i].m,
        durationMin: specs[i].dur,
        transfersCount: specs[i].tr,
        status: i == 1 ? JourneyStatus.cancelled : JourneyStatus.onTime,
      ),
  ];
}

void main() {
  test('selectTopRecommendedJourneys lọc 5 chuyến ưu tiên nhất và giữ thứ tự giờ đi tăng dần', () {
    final all = _sample18Journeys();
    final top5 = selectTopRecommendedJourneys(all);

    expect(top5, hasLength(5));
    // Không chọn chuyến bị hủy
    expect(top5.any((j) => j.status == JourneyStatus.cancelled), isFalse);
    // Các chuyến nhanh & ít đổi phải có mặt
    final ids = top5.map((j) => j.id).toSet();
    expect(ids.containsAll(['j03', 'j05', 'j07', 'j09']), isTrue);
    // Đảm bảo sắp xếp theo giờ xuất phát tăng dần
    for (var i = 1; i < top5.length; i++) {
      final prev = top5[i - 1].departure.actual!;
      final curr = top5[i].departure.actual!;
      expect(prev.isBefore(curr) || prev.isAtSameMomentAs(curr), isTrue);
    }
  });

  testWidgets('JourneyComparisonChart mặc định hiện 5 chuyến, bấm "Xem thêm 13 chuyến khác" và "Thu gọn"', (
    tester,
  ) async {
    final all = _sample18Journeys();
    Journey? tapped;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: JourneyComparisonChart(
              journeys: all,
              onSelectJourney: (j) => tapped = j,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mặc định chỉ có 5 dòng chuyến + nút "Xem thêm 13 chuyến khác"
    expect(find.byType(InkWell), findsNWidgets(6));
    expect(find.text('Xem thêm 13 chuyến khác'), findsOneWidget);
    expect(find.text('Thu gọn'), findsNothing);
    // Chuyến j08 (09:30, 460p, 6 đổi) bị ẩn khi thu gọn
    expect(find.text('09:30'), findsNothing);

    // Mở rộng toàn bộ 18 chuyến
    await tester.ensureVisible(find.text('Xem thêm 13 chuyến khác'));
    await tester.tap(find.text('Xem thêm 13 chuyến khác'));
    await tester.pumpAndSettle();

    expect(find.byType(InkWell), findsNWidgets(19)); // 18 hàng + 1 nút Thu gọn
    expect(find.text('Thu gọn'), findsOneWidget);
    expect(find.text('09:30'), findsOneWidget);

    // Bấm vào 1 hàng vẫn chọn đúng chuyến tương ứng
    await tester.ensureVisible(find.text('09:30'));
    await tester.tap(find.text('09:30'));
    await tester.pumpAndSettle();
    expect(tapped?.id, 'j08');

    // Thu gọn lại về 5 chuyến
    await tester.ensureVisible(find.text('Thu gọn'));
    await tester.tap(find.text('Thu gọn'));
    await tester.pumpAndSettle();

    expect(find.byType(InkWell), findsNWidgets(6));
    expect(find.text('Xem thêm 13 chuyến khác'), findsOneWidget);
    expect(find.text('09:30'), findsNothing);
  });

  testWidgets('JourneyComparisonChart không hiện nút xem thêm khi <= 5 chuyến và không tràn ở 360px x1.3', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final five = _sample18Journeys().take(5).toList();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: JourneyComparisonChart(
                journeys: five,
                onSelectJourney: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Xem thêm'), findsNothing);
    expect(find.text('Thu gọn'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
