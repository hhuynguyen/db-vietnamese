import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/state/settings_controller.dart';
import 'package:tau_duc/ui/screens/journey_detail_screen.dart';
import 'package:tau_duc/ui/widgets/journey_card.dart';

import '../support/fakes.dart';

bool _found(Finder f) {
  try {
    return f.evaluate().isNotEmpty;
  } on StateError {
    return false; // finder `.first` trên danh sách rỗng
  }
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  // Danh sách dựng lười: phần tử ở xa chưa tồn tại, cần cuộn xuống tới nó trước.
  final picker = find.byKey(const Key('station-picker-list'));
  final list = picker.evaluate().isNotEmpty ? picker : find.byKey(const Key('search-list'));
  if (!_found(f) && list.evaluate().isNotEmpty) {
    for (var i = 0; i < 60 && !_found(f); i++) {
      await tester.drag(list, const Offset(0, -150));
      await tester.pump();
    }
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

/// Kiểm tra bố cục ở mọi cỡ chữ (A-, A+, A++) và cỡ chữ hệ thống lớn trên màn hình điện thoại nhỏ.
/// Flutter báo lỗi "RenderFlex overflowed" thành exception trong test, nên test sẽ fail nếu chữ tràn.
void main() {
  const phones = {'360x760': Size(360, 760), '412x915': Size(412, 915)};

  for (final phone in phones.entries) {
    for (final level in FontLevel.values) {
      for (final systemScale in [1.0, 1.3]) {
        testWidgets('${phone.key} ${level.label} hệ thống x$systemScale: không tràn chữ', (tester) async {
          tester.view.physicalSize = phone.value * 3;
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = systemScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final settings = await makeSettings({'font_level': level.index});
          final repo = FakeRepo();
          await tester.pumpWidget(
            TauDucApp(repo: repo, settings: settings, tickets: makeTickets(), location: FakeLocationService()),
          );
          await tester.pumpAndSettle();

          expect(find.byTooltip('Menu'), findsOneWidget);
          expect(find.text('TÌM CHUYẾN TÀU'), findsOneWidget);

          // Mở màn chọn ga đi, chọn München Hbf; chọn ga đến qua màn hình tìm ga, rồi tìm chuyến.
          await tapVisible(tester, find.text('Bấm để chọn ga').first);
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('München Hbf').first);
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('Bấm để chọn ga'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Frankfurt Flughafen');
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pumpAndSettle();
          final airport = find.text('Frankfurt (Main) Flughafen Fernbahnhof');
          await tester.scrollUntilVisible(
            airport,
            200,
            scrollable: find
                .descendant(of: find.byKey(const Key('station-picker-list')), matching: find.byType(Scrollable))
                .first,
          );
          await tapVisible(tester, airport.first);
          await tester.pumpAndSettle();

          await tapVisible(tester, find.text('Tùy chọn giờ đi & loại tàu'));
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('Đi tàu nhanh'));
          await tester.pumpAndSettle();

          await tapVisible(tester, find.text('TÌM CHUYẾN TÀU'));
          await tester.pumpAndSettle();
          expect(repo.journeyCalls, 1);

          // Cuộn qua toàn bộ danh sách kết quả để mọi thẻ đều được dựng.
          final list = find.byType(Scrollable).first;
          await tester.scrollUntilVisible(find.text('Hủy chuyến (Zugausfall)'), 300, scrollable: list);
          await tester.scrollUntilVisible(find.byType(JourneyCard).first, -300, scrollable: list);
          // Thẻ danh sách đã tối giản: không còn banner chuyển gấp hay nút Chi tiết / Tìm chuyến khác,
          // thay vào đó hiện ký hiệu "!" giữa 2 chặng trên thanh LineBar.
          expect(find.textContaining('chỉ còn 3 phút', findRichText: true), findsNothing);
          expect(find.text('Chi tiết'), findsNothing);
          expect(find.text('Tìm chuyến khác'), findsNothing);
          expect(find.byKey(const Key('tight-transfer-indicator')), findsWidgets);

          // Nhấn trực tiếp vào thẻ chuyến đầu tiên để mở màn hình chi tiết.
          await tapVisible(tester, find.byType(JourneyCard).first);
          await tester.pumpAndSettle();
          expect(find.text('Chi tiết lộ trình'), findsOneWidget);
          final detailList = find
              .descendant(of: find.byType(JourneyDetailScreen), matching: find.byType(Scrollable))
              .first;
          for (var i = 0; i < 40 && !_found(find.textContaining('➔ Cửa', findRichText: true)); i++) {
            await tester.drag(detailList, const Offset(0, -150));
            await tester.pump();
          }
          expect(find.textContaining('➔ Cửa', findRichText: true), findsWidgets);
          for (var i = 0; i < 40 && !_found(find.textContaining('trạm dừng ở giữa')); i++) {
            await tester.drag(detailList, const Offset(0, -150));
            await tester.pump();
          }
          await tapVisible(tester, find.textContaining('trạm dừng ở giữa').first);
          await tester.pumpAndSettle();

          // Cuộn trong trang chi tiết tới điểm chuyển tàu gấp & nút Tìm lộ trình thay thế.
          await tester.scrollUntilVisible(
            find.textContaining('chỉ còn 3 phút', findRichText: true),
            200,
            scrollable: detailList,
          );
          await tester.scrollUntilVisible(
            find.text('Tìm lộ trình thay thế').first,
            200,
            scrollable: detailList,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tìm lộ trình thay thế').first);
          await tester.pumpAndSettle();
          expect(find.text('Lộ trình thay thế từ Nürnberg Hbf'), findsOneWidget);
          expect(repo.journeyCalls, 2);
        });
      }
    }
  }

  testWidgets('cỡ chữ được lưu lại và áp dụng', (tester) async {
    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cỡ chữ hiển thị'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Cỡ chữ rất lớn'));
    await tester.pumpAndSettle();
    expect(settings.fontLevel, FontLevel.extraLarge);
    final reopened = await reopenSettings();
    expect(reopened.fontLevel, FontLevel.extraLarge);
    final ctx = tester.element(find.text('TÌM CHUYẾN TÀU'));
    expect(MediaQuery.textScalerOf(ctx).scale(10), closeTo(15, 0.01));
  });

  testWidgets('nút Đổi chiều đổi ga đi và ga đến', (tester) async {
    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Bấm để chọn ga').first);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Berlin Hbf').first);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Đổi chiều'));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('^Ga đến: Berlin Hbf')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Ga đi: chưa chọn')), findsOneWidget);
  });
}
