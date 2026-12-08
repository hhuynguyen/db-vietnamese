import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Hai nút cạnh nhau; khi chữ lớn hoặc màn hình hẹp thì xếp dọc, mỗi nút rộng hết hàng
/// để chữ không bị cắt.
class AdaptiveButtonRow extends StatelessWidget {
  const AdaptiveButtonRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, c) {
        final stack = scale > 1.15 || c.maxWidth < 380;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: Touch.gap), children[i]],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: Touch.gap),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }
}
