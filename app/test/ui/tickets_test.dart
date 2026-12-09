import 'dart:typed_data';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tau_duc/app.dart';
import 'package:tau_duc/domain/models/ticket.dart';
import 'package:tau_duc/state/tickets_controller.dart';
import 'package:tau_duc/ui/screens/ticket_viewer_screen.dart';
import 'package:tau_duc/ui/theme/app_theme.dart';
import 'package:tau_duc/ui/widgets/ticket_card.dart';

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

    expect(find.text('TÌM CHUYẾN TÀU'), findsOneWidget);
    await tester.tap(find.text('Vé Của Tôi').last);
    await tester.pumpAndSettle();
    expect(find.text('Thêm Vé Mới'), findsOneWidget);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thông tin ứng dụng'));
    await tester.pumpAndSettle();
    expect(find.textContaining('BahnVN (Đi Tàu Dễ)'), findsOneWidget);
    expect(find.textContaining('transitous.org/sources'), findsOneWidget);
    expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);

    final dbAttribution = find.textContaining('Quelle: Deutsche Bahn AG');
    await tester.scrollUntilVisible(dbAttribution, 200, scrollable: find.byType(Scrollable).last);
    expect(dbAttribution, findsOneWidget);

    final dbLink = find.textContaining('developers.deutschebahn.com');
    await tester.scrollUntilVisible(dbLink, 200, scrollable: find.byType(Scrollable).last);
    expect(dbLink, findsOneWidget);

    final disclaimer = find.textContaining('biển báo điện tử và loa thông báo thực tế tại nhà ga');
    await tester.scrollUntilVisible(disclaimer, 200, scrollable: find.byType(Scrollable).last);
    expect(disclaimer, findsOneWidget);
  });

  test('lưu vé từ bytes và từ mã QR / Aztec giữ nguyên định dạng', () async {
    final store = FakeTicketStore();
    final c = TicketsController(store);

    expect(
      await c.addFromBytes(bytes: Uint8List.fromList([1, 2, 3]), ext: '.png', title: 'Vé PDF', holder: 'Bác Huy'),
      isTrue,
    );
    expect(c.tickets.first.imagePath, endsWith('.png'));

    expect(
      await c.addBarcode(
        barcodeData: 'UIC-TICKET-DATA-AZTEC',
        barcodeFormat: 'aztec',
        title: 'ICE 504',
        holder: 'Bác Huy',
      ),
      isTrue,
    );
    final saved = Ticket.fromJson(store.saved.first.toJson());
    expect(saved.isBarcode, isTrue);
    expect(saved.barcodeData, 'UIC-TICKET-DATA-AZTEC');
    expect(saved.barcodeFormat, 'aztec');
    expect(saved.imagePath, isEmpty);
  });

  testWidgets('TicketCard và TicketViewerScreen hiển thị vé mã QR/Aztec bằng BarcodeWidget', (tester) async {
    final aztecTicket = Ticket(
      id: 't1',
      title: 'Deutschlandticket',
      holder: 'Bác Huy',
      imagePath: '',
      createdAt: DateTime(2026, 12, 1),
      barcodeData: 'DB-DEUTSCHLANDTICKET-123456',
      barcodeFormat: 'aztec',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: TicketCard(ticket: aztecTicket, onBright: () {}, onDelete: () {}),
          ),
        ),
      ),
    );
    expect(find.byType(BarcodeWidget), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: TicketViewerScreen(ticket: aztecTicket),
      ),
    );
    expect(find.byType(BarcodeWidget), findsOneWidget);
    expect(find.text('Chủ vé: Bác Huy'), findsOneWidget);
  });
}
