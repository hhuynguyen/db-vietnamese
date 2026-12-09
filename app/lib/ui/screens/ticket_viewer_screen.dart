import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../domain/models/ticket.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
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
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.divider, width: 1)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.confirmation_number, size: 24, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ticket.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleLarge?.copyWith(color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: 'Đóng',
                    child: Material(
                      color: AppColors.surfaceLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                        side: const BorderSide(color: AppColors.outline, width: 1),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: Touch.min,
                          height: Touch.min,
                          child: Icon(Icons.close, size: 26, color: AppColors.ink),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.warnSoft,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.warnBorder, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wb_sunny, size: iconSize(context, 20), color: AppColors.warn),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Độ sáng màn hình: 100%',
                              style: t.labelMedium?.copyWith(color: AppColors.warn, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.divider, width: 1),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: InteractiveViewer(
                                maxScale: 4,
                                child: TicketVisual.fromTicket(ticket, barcodeSize: 260),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.zoom_in, size: 18, color: AppColors.inkMuted),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Chạm 2 lần để phóng to (tối đa ×4)',
                                    style: t.bodySmall?.copyWith(color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (ticket.holder != null) ...[
                      Text(
                        'Chủ vé: ${ticket.holder!}',
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      'Đưa mã này cho nhân viên soát vé (Zugbegleiter).',
                      textAlign: TextAlign.center,
                      style: t.bodyLarge?.copyWith(color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.check, size: iconSize(context, 24)),
                label: const Text('Xong, quay lại'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
