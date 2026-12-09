import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Nút nhỏ gọn chỉ hiển thị trên bản Web để tải trực tiếp file APK cho Android.
class AndroidApkDownloadButton extends StatelessWidget {
  const AndroidApkDownloadButton({
    super.key,
    this.visible = kIsWeb,
    this.url = AppInfo.androidApkUrl,
    this.launcher,
  });

  final bool visible;
  final String url;
  final Future<bool> Function(Uri uri)? launcher;

  Future<void> _download(BuildContext context) async {
    final uri = Uri.parse(url);
    var ok = false;
    try {
      ok = await (launcher != null
          ? launcher!(uri)
          : launchUrl(uri, mode: LaunchMode.externalApplication));
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không mở được link tải APK. Địa chỉ: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.center,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(Touch.min, Touch.min),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.outline, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: () => _download(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.android, size: 22, color: AppColors.ok),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Tải app Android (.apk)',
                style: t.labelMedium?.copyWith(color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.download, size: 20, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
