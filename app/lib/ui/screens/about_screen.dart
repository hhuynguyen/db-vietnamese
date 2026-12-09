import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/android_apk_button.dart';
import '../widgets/sub_app_bar.dart';

/// "Thông tin & Nguồn dữ liệu": giới thiệu app, bản quyền dữ liệu, miễn trừ trách nhiệm.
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
      appBar: const SubAppBar(title: 'Thông tin ứng dụng'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            // Phần 1 — Giới thiệu ứng dụng
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: AppColors.divider, width: 0.8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Image(
                          image: AssetImage('assets/brand/logo_mark.png'),
                          color: AppColors.onPrimary,
                          semanticLabel: 'Biểu tượng BahnVN',
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text('BahnVN (Đi Tàu Dễ)', style: t.headlineSmall?.copyWith(color: AppColors.ink)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Phiên bản v${AppInfo.version}',
                              style: t.bodyLarge?.copyWith(color: AppColors.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Dự án mã nguồn mở phi thương mại (FOSS) hỗ trợ cộng đồng người Việt tại Đức tra cứu lịch trình tàu xe và lưu vé tiện lợi, không rào cản kỹ thuật.',
                    style: t.bodyLarge?.copyWith(color: AppColors.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Phần 2 — Nguồn dữ liệu & Bản quyền (Datenquellen & Lizenzen)
            Semantics(
              header: true,
              child: Text(
                'Nguồn dữ liệu & Bản quyền (Datenquellen & Lizenzen)',
                style: t.titleLarge?.copyWith(color: AppColors.ink),
              ),
            ),
            const SizedBox(height: 12),
            _Section(
              icon: Icons.schedule,
              title: 'Lộ trình & Định tuyến (Fahrplandaten & Routing)',
              body:
                  'Cung cấp bởi Transitous (động cơ MOTIS 2).\n\n'
                  'Dữ liệu bản đồ & điểm dừng: © Người đóng góp cho OpenStreetMap (© OpenStreetMap contributors, ODbL).',
              links: [
                _LinkItem(
                  label: 'transitous.org/sources',
                  onTap: () => _open(context, AppInfo.transitousSourcesUrl),
                ),
                _LinkItem(
                  label: 'openstreetmap.org/copyright',
                  onTap: () => _open(context, AppInfo.osmCopyrightUrl),
                ),
              ],
            ),
            _Section(
              icon: Icons.train,
              title: 'Thông tin đường ray & Hạ tầng ga (Gleis- & Bahnhofsinformationen)',
              leadBoldLine: 'Quelle: Deutsche Bahn AG (DB InfraGO API).',
              body:
                  'Dữ liệu trạng thái đường ray thực tế và thay đổi đường ray được truy xuất qua cổng thông tin DB Open Data / RIS-Boards (OpenBoards).',
              links: [
                _LinkItem(
                  label: 'developers.deutschebahn.com',
                  onTap: () => _open(context, AppInfo.dbApiPortalUrl),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Phần 3 — Tuyên bố miễn trừ trách nhiệm pháp lý (Haftungsausschluss)
            _Section(
              icon: Icons.warning_amber_rounded,
              title: 'Miễn trừ trách nhiệm (Haftungsausschluss)',
              body:
                  'Ứng dụng này là công cụ hỗ trợ độc lập, không phải là sản phẩm chính thức của Deutsche Bahn AG hay bất kỳ đơn vị vận tải công cộng nào.\n\n'
                  '${AppInfo.disclaimer}',
              highlight: true,
            ),
            _Section(
              icon: Icons.code,
              title: 'Mã nguồn',
              body: 'BahnVN là dự án mã nguồn mở, miễn phí và không quảng cáo.',
              links: [
                _LinkItem(
                  label: AppInfo.sourceUrl.replaceFirst('https://', ''),
                  onTap: () => _open(context, AppInfo.sourceUrl),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (kIsWeb) ...[
              const AndroidApkDownloadButton(),
              const SizedBox(height: 12),
            ],
            Text(
              'Vé lưu trong tab "Vé Của Tôi" chỉ nằm trên điện thoại này.',
              textAlign: TextAlign.center,
              style: t.bodyLarge?.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkItem {
  const _LinkItem({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.body,
    this.leadBoldLine,
    this.links = const [],
    this.highlight = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? leadBoldLine;
  final List<_LinkItem> links;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? AppColors.warnSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(
          color: highlight ? AppColors.warnBorder.withValues(alpha: 0.35) : AppColors.divider,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: highlight ? AppColors.warn : AppColors.primary, size: iconSize(context, 24)),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: t.titleMedium?.copyWith(
                      color: highlight ? AppColors.warn : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (leadBoldLine != null) ...[
            Text(
              leadBoldLine!,
              style: t.bodyLarge?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
          ],
          Text(body, style: t.bodyLarge?.copyWith(color: highlight ? AppColors.warn : AppColors.ink)),
          if (links.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final link in links)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(Touch.min, Touch.min),
                    padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
                  ),
                  onPressed: link.onTap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          link.label,
                          style: t.bodyLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.open_in_new, size: 20, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
