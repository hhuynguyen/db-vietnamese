import 'package:material_ui/material_ui.dart';

import '../../domain/vi_text.dart';
import '../../state/tickets_controller.dart';
import '../theme/app_colors.dart';
import 'tickets_screen.dart';

/// Bước 2 khi thêm vé: xem lại ảnh, ghi tên vé, người dùng vé, hạn dùng (đều không bắt buộc).
class AddTicketScreen extends StatefulWidget {
  const AddTicketScreen({super.key, required this.imagePath, required this.controller});
  final String imagePath;
  final TicketsController controller;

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
    final ok = await widget.controller.add(
      imageSourcePath: widget.imagePath,
      title: _title.text,
      holder: _holder.text,
      validUntil: _validUntil,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Lưu vé mới')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: TicketImage(path: widget.imagePath),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _title,
                style: t.bodyLarge,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Tên vé', hintText: 'Ví dụ: Deutschlandticket'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _holder,
                style: t.bodyLarge,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Người dùng vé (không bắt buộc)',
                  hintText: 'Ví dụ: Bác Huy',
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined, size: 26),
                label: Text(
                  _validUntil == null ? 'Chọn ngày hết hạn (không bắt buộc)' : 'Còn hạn đến ${dateText(_validUntil!)}',
                ),
              ),
              if (_validUntil != null)
                TextButton(onPressed: () => setState(() => _validUntil = null), child: const Text('Bỏ ngày hết hạn')),
              if (widget.controller.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  widget.controller.error!,
                  style: t.bodyLarge?.copyWith(color: AppColors.danger, fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined, size: 28),
                label: Text(_saving ? 'Đang lưu…' : 'LƯU VÉ'),
              ),
              const SizedBox(height: 12),
              Text(
                'Vé chỉ lưu trên điện thoại này, không gửi đi đâu.',
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
