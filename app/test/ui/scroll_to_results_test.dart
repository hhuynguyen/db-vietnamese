import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('sau khi tìm, màn hình tự cuộn tới danh sách kết quả', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bấm để chọn ga').first);
    await tester.tap(find.text('Bấm để chọn ga').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('München Hbf').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bấm để chọn ga'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bấm để chọn ga'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Frankfurt');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frankfurt (Main) Flughafen Fernbahnhof').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('TÌM CHUYẾN TÀU'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TÌM CHUYẾN TÀU'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('4 chuyến phù hợp')).dy, lessThan(120));
  });
}
