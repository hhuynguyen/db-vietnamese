import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/domain/models/ticket.dart';
import 'package:tau_duc/state/tickets_controller.dart';

import '../support/fakes.dart';

void main() {
  test('vé còn hạn đến hết ngày ghi trên vé', () {
    final t = Ticket(
      id: 'a',
      title: 'Deutschlandticket',
      imagePath: 'x.jpg',
      createdAt: DateTime(2026, 12, 1),
      validUntil: DateTime(2026, 12, 31),
    );
    expect(t.isValidOn(DateTime(2026, 12, 31, 23, 59)), isTrue);
    expect(t.isValidOn(DateTime(2027, 1, 1, 0, 1)), isFalse);
    expect(Ticket.fromJson(t.toJson()).validUntil, DateTime(2026, 12, 31));
  });

  test('thêm và xóa vé lưu vào kho, xóa luôn ảnh', () async {
    final store = FakeTicketStore();
    final c = TicketsController(store);
    expect(await c.add(imageSourcePath: 've.jpg', title: '  ', holder: 'Bác Huy'), isTrue);
    expect(c.tickets.single.title, 'Vé tàu');
    expect(store.saved.single.holder, 'Bác Huy');
    await c.remove(c.tickets.single);
    expect(store.saved, isEmpty);
    expect(store.deleted, ['ve.jpg']);
  });

  testWidgets('thanh điều hướng mở tab Vé Của Tôi; nút Thông tin mở trang nguồn dữ liệu', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final settings = await makeSettings();
    await tester.pumpWidget(TauDucApp(repo: FakeRepo(), settings: settings, tickets: makeTickets()));
    await tester.pumpAndSettle();

    expect(find.text('Bác muốn đi tàu từ đâu?'), findsOneWidget);
    await tester.tap(find.text('Vé Của Tôi').last);
    await tester.pumpAndSettle();
    expect(find.text('Vé Đang Lưu Trên Máy'), findsOneWidget);
    expect(find.text('Thêm Vé Mới'), findsOneWidget);

    await tester.tap(find.byTooltip('Thông tin ứng dụng'));
    await tester.pumpAndSettle();
    expect(find.textContaining('transitous.org/sources'), findsOneWidget);
    expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);
    final disclaimer = find.textContaining('đối chiếu bảng điện tử tại ga');
    await tester.scrollUntilVisible(disclaimer, 200, scrollable: find.byType(Scrollable).last);
    expect(disclaimer, findsOneWidget);
  });
}
