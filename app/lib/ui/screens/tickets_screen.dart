import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/ticket.dart';
import '../../state/tickets_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/info_boxes.dart';
import '../widgets/ticket_card.dart';
import 'add_ticket_screen.dart';
import 'ticket_viewer_screen.dart';

/// Tab "Vé Của Tôi": vé lưu ngay trên máy, không cần tài khoản.
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key, required this.controller, this.picker});
  final TicketsController controller;

  /// Cho phép thay bằng bộ chọn ảnh giả khi kiểm thử.
  final Future<String?> Function(BuildContext context, ImageSource source)? picker;

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  TicketsController get _c => widget.controller;

  Future<String?> _pickImage(ImageSource source) async {
    if (widget.picker != null) return widget.picker!(context, source);
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 92, maxWidth: 2400);
      return file?.path;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không mở được máy ảnh / thư viện ảnh. Bác/Cô/Chú kiểm tra quyền truy cập trong Cài đặt.'),
          ),
        );
      }
      return null;
    }
  }

  /// Hỏi nguồn ảnh bằng hai nút lớn (không dùng thao tác ẩn).
  Future<void> _addTicket() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Thêm vé từ đâu?', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 28),
                label: const Text('Chụp ảnh vé'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 28),
                label: const Text('Chọn ảnh có sẵn (ảnh chụp màn hình)'),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    final path = await _pickImage(source);
    if (path == null || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddTicketScreen(imagePath: path, controller: _c),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu vé vào điện thoại.')));
    }
  }

  Future<void> _confirmDelete(Ticket t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa vé này?'),
        content: Text('Vé "${t.title}" và ảnh vé sẽ bị xóa khỏi điện thoại. Không thể khôi phục.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Giữ lại')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa vé'),
          ),
        ],
      ),
    );
    if (ok == true) await _c.remove(t);
  }

  void _openBright(Ticket t) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TicketViewerScreen(ticket: t)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          const SectionIntro(
            eyebrow: 'Vé của tôi',
            title: 'Vé Đang Lưu Trên Máy',
            subtitle: 'Không cần tài khoản, lưu thẳng vào điện thoại.',
          ),
          const SizedBox(height: 20),
          AddTicketTile(onTap: _addTicket),
          const SizedBox(height: 20),
          if (_c.error != null) ...[
            MessageBox(message: _c.error!, icon: Icons.error_outline),
            const SizedBox(height: 16),
          ],
          if (_c.loading) const Center(child: CircularProgressIndicator(strokeWidth: 5)),
          if (!_c.loading && _c.tickets.isEmpty)
            Text(
              'Chưa có vé nào. Bấm "Thêm Vé Mới" để chụp vé giấy hoặc chọn ảnh mã QR của vé.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.inkMuted),
            ),
          for (final t in _c.tickets) ...[
            TicketCard(ticket: t, onBright: () => _openBright(t), onDelete: () => _confirmDelete(t)),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

/// Ô nét đứt "Thêm Vé Mới – Ảnh chụp hoặc mã QR".
class AddTicketTile extends StatelessWidget {
  const AddTicketTile({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Thêm vé mới, từ ảnh chụp hoặc mã QR',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: const _DashedBorder(color: AppColors.outline, radius: 16),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.add, color: AppColors.primary, size: iconSize(context, 32)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Thêm Vé Mới', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Ảnh chụp hoặc mã QR', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                      ],
                    ),
                  ),
                  Icon(Icons.image_outlined, color: AppColors.primary, size: iconSize(context, 30)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Viền nét đứt bo góc cho ô "Thêm Vé Mới".
class _DashedBorder extends ShapeBorder {
  const _DashedBorder({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(2);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect.deflate(2));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = getOuterPath(rect.deflate(1));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 8), paint);
        d += 14;
      }
    }
  }

  @override
  ShapeBorder scale(double t) => this;
}

/// Ảnh vé (dùng chung cho thẻ vé và màn hình mở sáng).
class TicketImage extends StatelessWidget {
  const TicketImage({super.key, required this.path, this.fit = BoxFit.contain});
  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (context, _, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Không mở được ảnh vé.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}
