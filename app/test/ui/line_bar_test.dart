import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/theme/line_style.dart';
import 'package:tau_duc/ui/widgets/journey_card.dart';
import 'package:tau_duc/ui/widgets/timeline.dart';

StopPoint _stop(String name, {String? parentId, String? stopId}) => StopPoint(
  name: name,
  parentId: parentId,
  stopId: stopId,
  time: const TimePoint(
    planned: null,
    actual: null,
    plannedText: '18:32',
    actualText: '18:32',
    delayMin: 0,
    realtime: false,
  ),
);

Leg _transit(
  String line,
  int durationMin, {
  String mode = 'REGIONAL_RAIL',
  String? color,
  String? textColor,
}) => Leg(
  kind: LegKind.transit,
  mode: mode,
  modeLabel: 'Tàu',
  durationMin: durationMin,
  line: line,
  color: color,
  textColor: textColor,
  from: _stop('Ga A'),
  to: _stop('Ga B'),
);

Leg _walk(
  int durationMin, {
  String fromName = 'München Hbf',
  String toName = 'ZOB München',
  String? fromParentId,
  String? toParentId,
  int? distanceM = 300,
}) => Leg(
  kind: LegKind.walk,
  mode: 'WALK',
  modeLabel: 'Đi bộ',
  durationMin: durationMin,
  distanceM: distanceM,
  from: _stop(fromName, parentId: fromParentId),
  to: _stop(toName, parentId: toParentId),
);

Widget _wrapWidth(double width, Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  group('lineStyleFor đồng bộ màu theo loại phương tiện', () {
    test('ICE/IC/EC/TGV dùng xám than đậm #2C353D chữ trắng', () {
      for (final line in ['ICE 504', 'IC 2012', 'EC 115', 'TGV 9570']) {
        final s = lineStyleFor(_transit(line, 60, mode: 'HIGHSPEED_RAIL', color: '#FF0000'));
        expect(s.background, const Color(0xFF2C353D));
        expect(s.foreground, Colors.white);
      }
    });

    test('RE/RB/HLB dùng xám bạc #B4B9C0, viền #9CA3AF, chữ đen #111827 và bỏ qua màu ngẫu nhiên', () {
      final s1 = lineStyleFor(_transit('RE5', 45, color: '#FF6600'));
      final s2 = lineStyleFor(_transit('RB 26', 30, color: '#E11D48'));
      final s3 = lineStyleFor(_transit('HLB 75', 25, mode: 'RAIL', color: '#00AAFF'));
      for (final s in [s1, s2, s3]) {
        expect(s.background, const Color(0xFFB4B9C0));
        expect(s.border, const Color(0xFF9CA3AF));
        expect(s.foreground, const Color(0xFF111827));
      }
    });

    test('S-Bahn dùng xanh lá rừng đậm #3B7A33 chữ trắng', () {
      final s = lineStyleFor(_transit('S8', 25, mode: 'SUBURBAN', color: '#F59E0B'));
      expect(s.background, const Color(0xFF3B7A33));
      expect(s.foreground, Colors.white);
    });

    test('U-Bahn dùng xanh dương đậm #124BB8 chữ trắng', () {
      final s1 = lineStyleFor(_transit('U1', 15, mode: 'SUBWAY', color: '#FF00AA'));
      final s2 = lineStyleFor(_transit('U', 15, mode: 'RAIL'));
      for (final s in [s1, s2]) {
        expect(s.background, const Color(0xFF124BB8));
        expect(s.foreground, Colors.white);
      }
    });

    test('Bus thường dùng tím #7E4396 chữ trắng', () {
      final s = lineStyleFor(_transit('Bus 120', 20, mode: 'BUS', color: '#112233'));
      expect(s.background, const Color(0xFF7E4396));
      expect(s.foreground, Colors.white);
    });

    test('Bus thay thế tàu (SEV / Bus RE) dùng tím đỏ #9C1458 chữ trắng', () {
      final s1 = lineStyleFor(_transit('RE54', 40, mode: 'BUS', color: '#00FF00'));
      final s2 = lineStyleFor(_transit('SEV', 40, mode: 'BUS'));
      final s3 = lineStyleFor(_transit('Bus RE8', 40, mode: 'COACH'));
      for (final s in [s1, s2, s3]) {
        expect(s.background, const Color(0xFF9C1458));
        expect(s.foreground, Colors.white);
      }
    });
  });

  test('shortLineType trích xuất đúng loại tàu và SEV', () {
    expect(shortLineType(_transit('RE54', 30)), 'RE');
    expect(shortLineType(_transit('RB 26', 25)), 'RB');
    expect(shortLineType(_transit('S8', 15, mode: 'SUBURBAN')), 'S');
    expect(shortLineType(_transit('ICE 504', 90, mode: 'HIGHSPEED_RAIL')), 'ICE');
    expect(shortLineType(_transit('RE54', 45, mode: 'BUS')), 'SEV');
    expect(shortLineType(_transit('U6', 12, mode: 'SUBWAY')), 'U');
  });

  test('allocateSegmentWidths mở rộng chặng ngắn và giữ đúng tổng chiều rộng', () {
    final widths = allocateSegmentWidths([30, 30, 240], [50, 50, 50], 300);
    expect(widths[0], greaterThanOrEqualTo(50));
    expect(widths[1], greaterThanOrEqualTo(50));
    expect(widths[2], closeTo(200, 0.01));
    expect(widths.reduce((a, b) => a + b), closeTo(300, 0.01));
  });

  testWidgets('LineBar không hiện icon đi bộ giữa các tàu đổi cùng ga và không hiện ở cuối', (tester) async {
    final legs = [
      _transit('RE5', 45),
      _walk(4, fromName: 'Köln Hbf', toName: 'Köln Hbf', fromParentId: 'st1', toParentId: 'st1', distanceM: 80),
      _transit('RE11', 50),
      _walk(3, fromName: 'Dortmund Hbf', toName: 'Dortmund Hbf', fromParentId: 'st2', toParentId: 'st2', distanceM: 50),
      _transit('RE50', 35),
      _transit('RB53', 25),
      _transit('RE80', 90),
      // Đi bộ cùng ga ở cuối (không phải đi bộ tới điểm đến khác) -> không hiển thị
      _walk(1, fromName: 'Hamm Hbf', toName: 'Hamm Hauptbahnhof', fromParentId: 'st5', toParentId: 'st5', distanceM: 20),
    ];

    await tester.pumpWidget(_wrapWidth(340, LineBar(legs: legs)));
    await tester.pumpAndSettle();

    for (final expected in ['RE5', 'RE11', 'RE50', 'RB53', 'RE80']) {
      expect(find.text(expected), findsOneWidget);
    }
    expect(find.byIcon(Icons.directions_walk), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LineBar chỉ hiện icon đi bộ ở đúng vị trí có bước đi bộ thực sự (đầu, giữa khác trạm, cuối)', (
    tester,
  ) async {
    final legs = [
      _walk(7, fromName: 'Vị trí hiện tại', toName: 'München Hbf', distanceM: 450),
      _transit('ICE 504', 120, mode: 'HIGHSPEED_RAIL'),
      _walk(5, fromName: 'München Hbf', toName: 'ZOB München', distanceM: 320),
      _transit('Bus 120', 25, mode: 'BUS'),
      _walk(4, fromName: 'Marienplatz', toName: 'Điểm đến', distanceM: 280),
    ];

    await tester.pumpWidget(_wrapWidth(340, LineBar(legs: legs)));
    await tester.pumpAndSettle();

    expect(find.text('ICE 504'), findsOneWidget);
    expect(find.text('Bus 120'), findsOneWidget);
    expect(find.byIcon(Icons.directions_walk), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('LineBar nhiều chặng (6 chặng) trên mobile hẹp xuống dòng gọn, không tràn', (tester) async {
    final legs = [
      _transit('RE5', 45),
      _walk(5, fromName: 'Ga 1', toName: 'Ga 2', distanceM: 250),
      _transit('RE2', 50),
      _transit('S8', 25, mode: 'SUBURBAN'),
      _transit('RE54', 35),
      _transit('RE54', 180, mode: 'BUS'), // đổi tàu -> SEV: fallback 1 icon đi bộ
      _transit('RE80', 320), // đổi SEV -> tàu: fallback 1 icon đi bộ
    ];

    for (final width in [300.0, 220.0]) {
      await tester.pumpWidget(_wrapWidth(width, LineBar(legs: legs)));
      await tester.pumpAndSettle();

      for (final expected in ['RE5', 'RE2', 'S8', 'RE54', 'SEV RE54', 'RE80']) {
        expect(find.text(expected), findsOneWidget);
      }
      // 1 walk thực (Ga 1 -> Ga 2) + 2 walk chuyển loại hình (RE54 <-> SEV RE54 <-> RE80)
      expect(find.byIcon(Icons.directions_walk), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Fallback khi thiếu leg walk: chỉ hiện icon đi bộ khi đổi nhóm tàu <-> bus/U-Bahn, không hiện giữa RE/S/ICE', (
    tester,
  ) async {
    final railOnly = [
      _transit('RE5', 40),
      _transit('S8', 25, mode: 'SUBURBAN'),
      _transit('ICE 504', 90, mode: 'HIGHSPEED_RAIL'),
    ];
    await tester.pumpWidget(_wrapWidth(300, LineBar(legs: railOnly)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.directions_walk), findsNothing);

    final mixed = [
      _transit('RE2', 40),
      _transit('Bus 120', 20, mode: 'BUS'),
      _transit('U6', 15, mode: 'SUBWAY'),
    ];
    await tester.pumpWidget(_wrapWidth(300, LineBar(legs: mixed)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.directions_walk), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  group('LineBar hiển thị ký hiệu "!" khi chuyển tàu gấp', () {
    Transfer transfer({required bool tight, bool missed = false, int minutes = 3}) => Transfer(
      station: 'Nürnberg Hbf',
      minutes: minutes,
      plannedMinutes: 15,
      tight: tight,
      missed: missed,
    );

    testWidgets('hiện ký hiệu "!" giữa 2 chặng chuyển gấp ở cả 1 hàng và khi xuống dòng', (tester) async {
      final legs = [
        _transit('RE5', 45),
        _transit('10X', 30, mode: 'BUS'),
        _transit('S9', 25, mode: 'SUBURBAN'),
      ];
      final transfers = [
        transfer(tight: true, minutes: 3),
        transfer(tight: false, minutes: 14),
      ];

      for (final width in [340.0, 220.0]) {
        await tester.pumpWidget(_wrapWidth(width, LineBar(legs: legs, transfers: transfers)));
        await tester.pumpAndSettle();

        final badge = find.byKey(const Key('tight-transfer-indicator'));
        expect(badge, findsOneWidget);
        expect(find.text('!'), findsOneWidget);

        // Nằm giữa RE5 (trái) và 10X (phải) khi trên 1 hàng.
        if (width == 340.0) {
          final re5Right = tester.getTopRight(find.text('RE5')).dx;
          final badgeCenter = tester.getCenter(badge).dx;
          final busLeft = tester.getTopLeft(find.text('10X')).dx;
          expect(badgeCenter, greaterThan(re5Right));
          expect(badgeCenter, lessThan(busLeft));
        }
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('không hiện ký hiệu "!" khi thời gian đổi tàu bình thường', (tester) async {
      final legs = [_transit('RE5', 45), _transit('S9', 25, mode: 'SUBURBAN')];
      final transfers = [transfer(tight: false, minutes: 15)];

      await tester.pumpWidget(_wrapWidth(340, LineBar(legs: legs, transfers: transfers)));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tight-transfer-indicator')), findsNothing);
      expect(find.text('!'), findsNothing);
    });
  });

  testWidgets('JourneyCard tối giản ẩn accordion/nút cũ và kích hoạt onDetails khi chạm thẻ', (tester) async {
    var detailTapped = false;
    final journey = Journey(
      id: 'j1',
      departure: const TimePoint(
        planned: null,
        actual: null,
        plannedText: '14:00',
        actualText: '14:00',
        delayMin: 0,
        realtime: true,
      ),
      arrival: const TimePoint(
        planned: null,
        actual: null,
        plannedText: '15:30',
        actualText: '15:30',
        delayMin: 0,
        realtime: true,
      ),
      durationMin: 90,
      transfersCount: 1,
      status: JourneyStatus.onTime,
      hasRealtime: true,
      trackChanged: false,
      tightTransfer: true,
      transfers: const [
        Transfer(
          station: 'Nürnberg Hbf',
          minutes: 3,
          plannedMinutes: 15,
          tight: true,
          missed: false,
        ),
      ],
      legs: [_transit('ICE 1005', 50, mode: 'HIGHSPEED_RAIL'), _transit('RE50', 37)],
      lines: const ['ICE 1005', 'RE50'],
    );

    await tester.pumpWidget(
      _wrapWidth(
        360,
        JourneyCard(
          journey: journey,
          onDetails: () => detailTapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết'), findsNothing);
    expect(find.text('Tìm chuyến khác'), findsNothing);
    expect(find.textContaining('Xem '), findsNothing);
    expect(find.textContaining('chỉ còn 3 phút'), findsNothing);
    expect(find.byKey(const Key('tight-transfer-indicator')), findsOneWidget);

    await tester.tap(find.byType(JourneyCard));
    await tester.pumpAndSettle();
    expect(detailTapped, isTrue);
  });
}
