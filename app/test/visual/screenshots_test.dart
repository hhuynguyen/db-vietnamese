// Chụp ảnh màn hình thật (font Roboto + Material Icons) ở các cỡ chữ để kiểm tra trực quan.
// Chạy: flutter test test/visual --update-goldens   -> ảnh nằm trong test/visual/goldens/
// Chạy lại không có --update-goldens để so sánh, phát hiện thay đổi giao diện ngoài ý muốn.
@Tags(['visual'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/domain/models/ticket.dart';
import 'package:tau_duc/state/settings_controller.dart';
import 'package:tau_duc/state/tickets_controller.dart';
import 'package:tau_duc/ui/widgets/journey_card.dart';

import '../support/fakes.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? 'D:/flutter';
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('$sdk/bin/cache/artifacts/material_fonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

bool _found(Finder f) {
  try {
    return f.evaluate().isNotEmpty;
  } on StateError {
    return false;
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Danh sách dựng lười: cuộn xuống cho tới khi phần tử được dựng.
  final list = find.byKey(const Key('search-list'));
  for (var i = 0; i < 60 && !_found(f) && list.evaluate().isNotEmpty; i++) {
    await tester.drag(list, const Offset(0, -150));
    await tester.pump();
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']);
    await _loadFont('MaterialIcons', ['materialicons-regular.otf']);
  });

  for (final level in FontLevel.values) {
    final name = switch (level) {
      FontLevel.normal => 'a_minus',
      FontLevel.large => 'a_plus',
      FontLevel.extraLarge => 'a_plus_plus',
    };

    testWidgets('ảnh màn hình $name', (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      final settings = await makeSettings({'font_level': level.index});
      final qr = File('test/fixtures/ticket_qr.png').absolute.path;
      final store = FakeTicketStore()
        ..saved = [
          Ticket(
            id: 'demo',
            title: 'Vé Tháng Deutschlandticket',
            holder: 'Bác Huy',
            validUntil: DateTime.now().add(const Duration(days: 20)),
            imagePath: qr,
            createdAt: DateTime(2026, 12, 1),
          ),
        ];
      final tickets = TicketsController(store);
      await tickets.load();
      await tester.pumpWidget(
        TauDucApp(repo: FakeRepo(), settings: settings, tickets: tickets, location: FakeLocationService()),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_1_home.png'));

      await _tap(tester, find.text('Bấm để chọn ga').first);
      await _tap(tester, find.text('München Hbf').first);
      await _tap(tester, find.text('Bấm để chọn ga'));
      await tester.enterText(find.byType(TextField), 'Frankfurt');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_2_picker.png'));
      await _tap(tester, find.text('Frankfurt (Main) Flughafen Fernbahnhof').first);

      await _tap(tester, find.text('TÌM CHUYẾN TÀU'));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_3_results.png'));

      await tester.scrollUntilVisible(
        find.text('Hủy chuyến (Zugausfall)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_4_cancelled.png'));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
      await tester.pumpAndSettle();
      for (var i = 0; i < 30 && find.byType(JourneyCard).evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      await _tap(tester, find.byType(JourneyCard).first);
      await _tap(tester, find.textContaining('trạm dừng ở giữa').first);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_5_detail.png'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_6_detail_transfer.png'));

      // Tab "Vé Của Tôi" (ảnh vé đọc từ ổ đĩa: cần runAsync để giải mã ảnh).
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vé Của Tôi').last);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final ctx = tester.element(find.text('Thêm Vé Mới'));
        await precacheImage(FileImage(File(qr)), ctx);
      });
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_7_tickets.png'));

      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thông tin ứng dụng'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_8_about.png'));
    });
  }
}
