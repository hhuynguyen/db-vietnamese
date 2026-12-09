import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../domain/vi_text.dart';
import '../../state/tickets_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/sub_app_bar.dart';
import 'tickets_screen.dart';

/// Bước 2 khi thêm vé: xem lại ảnh/mã vạch, ghi tên vé, người dùng vé, hạn dùng (đều không bắt buộc).
class AddTicketScreen extends StatefulWidget {
  const AddTicketScreen({
    super.key,
    required this.controller,
    this.imagePath,
    this.imageBytes,
    this.imageExt,
    this.barcodeData,
    this.barcodeFormat,
  });

  final TicketsController controller;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String? imageExt;
  final String? barcodeData;
  final String? barcodeFormat;

  @override
  State<AddTicketScreen> createState() => _AddTicketScreenState();
}

class _AddTicketScreenState extends State<AddTicketScreen> {
  final _title = TextEditingController(text: 'Deutschlandticket');
  final _holder = TextEditingController();
  DateTime? _validUntil;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _holder.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = await showDatePicker(
      context: context,
      initialDate: _validUntil ?? DateTime(now.year, now.month + 1, 0), // cuối tháng này
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 3 * 365)),
      helpText: 'VÉ CÒN HẠN ĐẾN NGÀY',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (d != null) setState(() => _validUntil = d);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final bool ok;
    if (widget.barcodeData != null && widget.barcodeData!.isNotEmpty) {
      ok = await widget.controller.addBarcode(
        barcodeData: widget.barcodeData!,
        barcodeFormat: widget.barcodeFormat ?? 'qr',
        title: _title.text,
        holder: _holder.text,
        validUntil: _validUntil,
      );
    } else if (widget.imageBytes != null) {
      ok = await widget.controller.addFromBytes(
        bytes: widget.imageBytes!,
        ext: widget.imageExt ?? '.png',
        title: _title.text,
        holder: _holder.text,
        validUntil: _validUntil,
      );
    } else {
      ok = await widget.controller.add(
        imageSourcePath: widget.imagePath ?? '',
        title: _title.text,
        holder: _holder.text,
        validUntil: _validUntil,
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const SubAppBar(title: 'Lưu vé mới'),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.divider, width: 1),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: TicketVisual(
                            imagePath: widget.imagePath,
                            imageBytes: widget.imageBytes,
                            barcodeData: widget.barcodeData,
                            barcodeFormat: widget.barcodeFormat,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.barcodeData != null && widget.barcodeData!.isNotEmpty
                            ? 'Đã quét mã vé sẵn sàng lưu'
                            : 'Ảnh vé đã chọn sẵn sàng lưu',
                        style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Tên vé', style: t.labelMedium?.copyWith(color: AppColors.ink)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _title,
                        style: t.bodyLarge,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(hintText: 'Ví dụ: Deutschlandticket'),
                      ),
                      const SizedBox(height: 16),
                      Text('Người dùng vé (không bắt buộc)', style: t.labelMedium?.copyWith(color: AppColors.ink)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _holder,
                        style: t.bodyLarge,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(hintText: 'Ví dụ: Bác Huy'),
                      ),
                      const SizedBox(height: 16),
                      Text('Ngày hết hạn (không bắt buộc)', style: t.labelMedium?.copyWith(color: AppColors.ink)),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(Touch.primary),
                          backgroundColor: _validUntil != null ? AppColors.okSoft : AppColors.surfaceLow,
                          foregroundColor: _validUntil != null ? AppColors.ok : AppColors.ink,
                          side: BorderSide(
                            color: _validUntil != null ? AppColors.secondary : AppColors.outline,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onPressed: _pickDate,
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_month,
                              size: 22,
                              color: _validUntil != null ? AppColors.ok : AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _validUntil == null
                                    ? 'Chọn ngày hết hạn (không bắt buộc)'
                                    : 'Còn hạn đến ${dateText(_validUntil!)}',
                                style: t.labelMedium?.copyWith(
                                  color: _validUntil != null ? AppColors.ok : AppColors.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              _validUntil != null ? Icons.edit : Icons.chevron_right,
                              size: 22,
                              color: _validUntil != null ? AppColors.ok : AppColors.inkMuted,
                            ),
                          ],
                        ),
                      ),
                      if (_validUntil != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(Touch.min),
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.inkMuted,
                            side: const BorderSide(color: AppColors.outline, width: 1),
                          ),
                          onPressed: () => setState(() => _validUntil = null),
                          child: const Text('Bỏ ngày hết hạn'),
                        ),
                      ],
                      if (widget.controller.error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          widget.controller.error!,
                          style: t.bodyLarge?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
                        onPressed: _saving ? null : _save,
                        icon: const Icon(Icons.save, size: 24),
                        label: Text(_saving ? 'Đang lưu…' : 'LƯU VÉ'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(Icons.lock, size: 20, color: AppColors.primary),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Vé chỉ lưu trên điện thoại này, không gửi đi đâu.',
                              textAlign: TextAlign.center,
                              style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
