import 'dart:convert';
import 'dart:io';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/tickets/pdf_rasterizer.dart';
import '../../domain/models/ticket.dart';
import '../../state/tickets_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/info_boxes.dart';
import '../widgets/ticket_card.dart';
import 'add_ticket_screen.dart';
import 'scan_ticket_screen.dart';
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

enum _AddTicketChoice { scan, uploadFile, gallery, camera }

class _TicketsScreenState extends State<TicketsScreen> {
  TicketsController get _c => widget.controller;

  Future<void> _openAddScreen(AddTicketScreen screen) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu vé vào điện thoại.')));
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (widget.picker != null) {
      final path = await widget.picker!(context, source);
      if (path != null && mounted) await _openAddScreen(AddTicketScreen(imagePath: path, controller: _c));
      return;
    }
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 92, maxWidth: 2400);
      if (file == null || !mounted) return;
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        await _openAddScreen(AddTicketScreen(imageBytes: bytes, imageExt: '.jpg', controller: _c));
      } else {
        await _openAddScreen(AddTicketScreen(imagePath: file.path, controller: _c));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không mở được máy ảnh / thư viện ảnh. Bác/Cô/Chú kiểm tra quyền truy cập trong Cài đặt.'),
          ),
        );
      }
    }
  }

  Future<void> _scanBarcode() async {
    final scanned = await Navigator.of(context).push<ScannedTicketBarcode>(
      MaterialPageRoute(builder: (_) => const ScanTicketScreen()),
    );
    if (scanned == null || !mounted) return;
    await _openAddScreen(
      AddTicketScreen(barcodeData: scanned.data, barcodeFormat: scanned.format, controller: _c),
    );
  }

  Future<void> _uploadFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.single;
      final ext = (file.extension ?? '').toLowerCase();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không đọc được tệp đã chọn.')));
        return;
      }
      if (ext == 'pdf') {
        final png = await renderPdfFirstPageToPng(bytes);
        if (!mounted) return;
        if (png == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không đọc được tệp PDF này. Bác/Cô/Chú thử chọn ảnh hoặc chụp mã QR.')),
          );
          return;
        }
        await _openAddScreen(AddTicketScreen(imageBytes: png, imageExt: '.png', controller: _c));
      } else {
        final imageExt = ext.isEmpty ? '.jpg' : '.$ext';
        await _openAddScreen(AddTicketScreen(imageBytes: bytes, imageExt: imageExt, controller: _c));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được trình chọn tệp. Bác/Cô/Chú vui lòng thử lại.')),
        );
      }
    }
  }

  /// Hỏi nguồn vé bằng các nút lớn rõ ràng (không dùng thao tác ẩn).
  Future<void> _addTicket() async {
    final choice = await showModalBottomSheet<_AddTicketChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Thêm vé từ đâu?', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, _AddTicketChoice.scan),
                icon: const Icon(Icons.qr_code_scanner, size: 26),
                label: const Text('Quét mã QR / Aztec'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, _AddTicketChoice.uploadFile),
                icon: const Icon(Icons.upload_file, size: 26),
                label: const Text('Tải tệp vé (PDF / Ảnh)'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, _AddTicketChoice.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 26),
                label: const Text('Chọn ảnh có sẵn (ảnh chụp màn hình)'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, _AddTicketChoice.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 26),
                label: const Text('Chụp ảnh vé'),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case _AddTicketChoice.scan:
        await _scanBarcode();
      case _AddTicketChoice.uploadFile:
        await _uploadFile();
      case _AddTicketChoice.gallery:
        await _pickImage(ImageSource.gallery);
      case _AddTicketChoice.camera:
        await _pickImage(ImageSource.camera);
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
        color: AppColors.surfaceLow,
        shape: const _DashedBorder(color: AppColors.primary, radius: 8),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                    child: Icon(Icons.add, color: AppColors.onPrimary, size: iconSize(context, 28)),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Thêm Vé Mới', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('Tải tệp PDF/ảnh hoặc quét mã QR', style: t.bodyMedium?.copyWith(color: AppColors.inkMuted)),
                      ],
                    ),
                  ),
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

/// Hiển thị vé dạng mã QR/Aztec sắc nét hoặc ảnh vé (từ tệp/bộ nhớ/data URL).
class TicketVisual extends StatelessWidget {
  const TicketVisual({
    super.key,
    this.imagePath,
    this.imageBytes,
    this.barcodeData,
    this.barcodeFormat,
    this.barcodeSize = 200,
    this.fit = BoxFit.contain,
  });

  factory TicketVisual.fromTicket(Ticket ticket, {Key? key, double barcodeSize = 200}) => TicketVisual(
    key: key,
    imagePath: ticket.imagePath,
    barcodeData: ticket.barcodeData,
    barcodeFormat: ticket.barcodeFormat,
    barcodeSize: barcodeSize,
  );

  final String? imagePath;
  final Uint8List? imageBytes;
  final String? barcodeData;
  final String? barcodeFormat;
  final double barcodeSize;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (barcodeData != null && barcodeData!.isNotEmpty) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.all(8),
        child: Center(
          child: BarcodeWidget(
            barcode: barcodeFormat == 'aztec' ? Barcode.aztec() : Barcode.qrCode(),
            data: barcodeData!,
            backgroundColor: Colors.white,
            color: Colors.black,
            width: barcodeSize,
            height: barcodeSize,
            drawText: false,
          ),
        ),
      );
    }
    return TicketImage(path: imagePath ?? '', bytes: imageBytes, fit: fit);
  }
}

/// Ảnh vé (dùng chung cho thẻ vé và màn hình mở sáng).
class TicketImage extends StatelessWidget {
  const TicketImage({super.key, required this.path, this.bytes, this.fit = BoxFit.contain});
  final String path;
  final Uint8List? bytes;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget error(BuildContext ctx, Object _, StackTrace? _) => Padding(
      padding: const EdgeInsets.all(24),
      child: Text('Không mở được ảnh vé.', textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyLarge),
    );
    if (bytes != null) {
      return Image.memory(bytes!, fit: fit, errorBuilder: error);
    }
    if (path.startsWith('data:')) {
      final comma = path.indexOf(',');
      if (comma > 0) {
        try {
          return Image.memory(base64Decode(path.substring(comma + 1)), fit: fit, errorBuilder: error);
        } catch (_) {}
      }
    }
    if (kIsWeb || path.isEmpty) {
      return error(context, 'missing', null);
    }
    return Image.file(File(path), fit: fit, errorBuilder: error);
  }
}
