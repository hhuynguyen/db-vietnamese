import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/ui/screens/journey_detail_screen.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';

import '../support/fakes.dart';

void main() {
  test('Radii.concentric tính bán kính góc trong đồng tâm và giới hạn tối thiểu 8dp', () {
    expect(Radii.concentric(Radii.card, 12), 12.0);
    expect(Radii.concentric(Radii.glassBar, 4), 26.0);
    expect(Radii.concentric(Radii.glassAccessory, 6), 20.0);
    expect(Radii.concentric(12, 16), 8.0);
  });

  testWidgets('Floating Tab Bar mở rộng, chuyển tab và hiển thị tabViewBottomAccessory', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('liquid-floating-tab-bar')), findsOneWidget);
    expect(find.byKey(const Key('liquid-bottom-accessory')), findsOneWidget);
    expect(find.byKey(const Key('chrome-expanded')), findsOneWidget);
    expect(find.text('Chuyến tàu sắp đi'), findsOneWidget);

    await tester.tap(find.text('Vé Của Tôi').last);
    await tester.pumpAndSettle();
    expect(find.text('Thêm Vé Mới'), findsOneWidget);

    await tester.tap(find.text('Tra Tàu').last);
    await tester.pumpAndSettle();
    expect(find.text('TÌM CHUYẾN TÀU'), findsOneWidget);
  });

  testWidgets('tabViewBottomAccessory cập nhật theo kết quả tìm và mở JourneyDetailScreen khi chạm', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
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

    // Khi có kết quả, accessory hiển thị giờ chuyến đầu tiên thay cho trạng thái chờ.
    expect(find.text('Chuyến tàu sắp đi'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('liquid-bottom-accessory')),
        matching: find.textContaining('→'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('liquid-bottom-accessory')));
    await tester.pumpAndSettle();
    expect(find.byType(JourneyDetailScreen), findsOneWidget);
    expect(find.text('Chi tiết lộ trình'), findsOneWidget);
  });

  testWidgets('cuộn xuống thu gọn Floating Tab Bar ghép cạnh accessory và cuộn lên mở rộng lại', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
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

    final list = find.byKey(const Key('search-list'));
    // Cuộn xuống đủ ngưỡng (> 56dp, delta > 8dp) để thu gọn thanh điều hướng.
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chrome-collapsed')), findsOneWidget);
    expect(find.byKey(const Key('liquid-bottom-accessory')), findsOneWidget);

    // Cuộn lên lại đầu danh sách để mở rộng thanh điều hướng.
    await tester.drag(list, const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chrome-expanded')), findsOneWidget);
  });

  testWidgets('hỗ trợ High Contrast và Reduce Motion trên màn hình nhỏ 360x760 không tràn chữ', (tester) async {
    tester.view.physicalSize = const Size(360, 760) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      highContrast: true,
      disableAnimations: true,
    );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('liquid-floating-tab-bar')), findsOneWidget);
    expect(find.byKey(const Key('liquid-bottom-accessory')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
