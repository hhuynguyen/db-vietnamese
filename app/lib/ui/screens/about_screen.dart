import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// "Thông tin & Nguồn dữ liệu": tên app, nguồn lịch trình, bản quyền bản đồ, miễn trừ trách nhiệm.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không mở được trang. Địa chỉ: $url')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Thông tin ứng dụng')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Semantics(
              header: true,
              child: Text(
                AppInfo.name,
                style: t.headlineSmall?.copyWith(color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 6),
            Text('Ứng dụng phi thương mại, mã nguồn mở. Phiên bản ${AppInfo.version}.', style: t.bodyLarge),
            const SizedBox(height: 20),
            _Section(
              icon: Icons.schedule,
              title: 'Nguồn dữ liệu lịch trình',
              body:
                  'Giờ tàu và xe công cộng lấy từ Transitous – dịch vụ tra cứu mở, tổng hợp dữ liệu '
                  'của các hãng vận tải. Danh sách nguồn dữ liệu đầy đủ:',
              linkLabel: 'transitous.org/sources',
              onLink: () => _open(context, AppInfo.transitousSourcesUrl),
            ),
            _Section(
              icon: Icons.map_outlined,
              title: 'Bản quyền bản đồ',
              body: AppInfo.osmNotice,
              linkLabel: 'openstreetmap.org/copyright',
              onLink: () => _open(context, AppInfo.osmCopyrightUrl),
            ),
            _Section(
              icon: Icons.warning_amber_rounded,
              title: 'Lưu ý quan trọng',
              body: AppInfo.disclaimer,
              highlight: true,
            ),
            _Section(
              icon: Icons.code,
              title: 'Mã nguồn',
              body: 'Mã nguồn công khai của ứng dụng:',
              linkLabel: AppInfo.sourceUrl.replaceFirst('https://', ''),
              onLink: () => _open(context, AppInfo.sourceUrl),
            ),
            const SizedBox(height: 8),
            Text(
              'Ứng dụng không thuộc và không liên kết với Deutsche Bahn hay hãng vận tải nào. '
              'Vé lưu trong tab "Vé Của Tôi" chỉ nằm trên điện thoại này.',
              style: t.bodyMedium?.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.body,
    this.linkLabel,
    this.onLink,
    this.highlight = false,
  });
  final IconData icon;
  final String title;
  final String body;
  final String? linkLabel;
  final VoidCallback? onLink;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? AppColors.warnSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? AppColors.warnBorder : AppColors.divider, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: highlight ? AppColors.warn : AppColors.primary, size: iconSize(context, 26)),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(body, style: t.bodyLarge?.copyWith(color: highlight ? AppColors.warn : AppColors.ink)),
          if (linkLabel != null && onLink != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(Touch.min, Touch.min)),
                onPressed: onLink,
                icon: const Icon(Icons.open_in_new, size: 22),
                label: Text(linkLabel!, style: const TextStyle(decoration: TextDecoration.underline)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
