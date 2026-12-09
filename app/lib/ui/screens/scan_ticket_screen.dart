import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/info_boxes.dart';
import '../widgets/sub_app_bar.dart';

/// Kết quả quét mã QR / Aztec từ màn hình camera.
class ScannedTicketBarcode {
  const ScannedTicketBarcode({required this.data, required this.format});
  final String data;
  final String format; // 'qr' | 'aztec'
}

/// Màn hình quét mã QR hoặc mã Aztec trên vé giấy / màn hình khác.
class ScanTicketScreen extends StatefulWidget {
  const ScanTicketScreen({super.key});

  @override
  State<ScanTicketScreen> createState() => _ScanTicketScreenState();
}

class _ScanTicketScreenState extends State<ScanTicketScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode, BarcodeFormat.aztec],
  );
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final value = (b.rawValue ?? b.displayValue ?? '').trim();
      if (value.isEmpty) continue;
      _handled = true;
      final fmt = b.format == BarcodeFormat.aztec ? 'aztec' : 'qr';
      Navigator.of(context).pop(ScannedTicketBarcode(data: value, format: fmt));
      return;
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {
      // Thiết bị không có đèn flash.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const SubAppBar(title: 'Quét mã vé'),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(16),
              child: Text(
                'Đưa mã QR hoặc mã Aztec trên vé vào khung hình',
                textAlign: TextAlign.center,
                style: t.titleMedium?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                    errorBuilder: (context, error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: MessageBox(
                          message:
                              'Không mở được camera để quét mã. Bác/Cô/Chú kiểm tra quyền Camera '
                              'trong Cài đặt hoặc chọn "Tải tệp vé (PDF / Ảnh)".',
                          icon: Icons.videocam_off_outlined,
                          actionLabel: 'Quay lại',
                          actionIcon: Icons.arrow_back,
                          onRetry: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(Touch.primary),
                  backgroundColor: _torchOn ? AppColors.primarySoft : AppColors.surfaceLow,
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.outline, width: 1),
                ),
                onPressed: _toggleTorch,
                icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off, size: 24),
                label: Text(_torchOn ? 'Tắt đèn pin' : 'Bật đèn pin'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
