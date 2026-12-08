import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../domain/models/ticket.dart';
import '../theme/app_colors.dart';
import 'tickets_screen.dart';

/// Hiện vé toàn màn hình, nền trắng, độ sáng tối đa để máy soát vé đọc mã QR dễ.
/// Rời màn hình thì trả độ sáng về như cũ.
class TicketViewerScreen extends StatefulWidget {
  const TicketViewerScreen({super.key, required this.ticket});
  final Ticket ticket;

  @override
  State<TicketViewerScreen> createState() => _TicketViewerScreenState();
}

class _TicketViewerScreenState extends State<TicketViewerScreen> {
  @override
  void initState() {
    super.initState();
    _setBright(true);
  }

  @override
  void dispose() {
    _setBright(false);
    super.dispose();
  }

  Future<void> _setBright(bool on) async {
    try {
      if (on) {
        await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
      } else {
        await ScreenBrightness.instance.resetApplicationScreenBrightness();
      }
    } on PlatformException catch (_) {
      // Máy không cho chỉnh độ sáng: vẫn hiện vé bình thường.
    } on MissingPluginException catch (_) {
      // Môi trường kiểm thử / nền tảng chưa hỗ trợ.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ticket = widget.ticket;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(ticket.title),
        leading: IconButton(
          tooltip: 'Đóng',
          iconSize: 30,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: TicketImage(path: ticket.imagePath),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ticket.holder != null)
                    Text(
                      ticket.holder!,
                      textAlign: TextAlign.center,
                      style: t.headlineSmall?.copyWith(color: AppColors.primary),
                    ),
                  Text(
                    'Đưa mã này cho nhân viên soát vé (Zugbegleiter).',
                    textAlign: TextAlign.center,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Xong, quay lại')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
