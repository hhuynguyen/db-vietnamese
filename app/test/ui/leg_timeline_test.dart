import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/domain/vi_text.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/leg_timeline.dart';
import 'package:tau_duc/ui/widgets/timeline.dart';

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
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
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
}
