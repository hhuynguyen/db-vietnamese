import 'package:material_ui/material_ui.dart';

import '../../data/repositories/journey_repository.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/tickets_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import 'about_screen.dart';
import 'home_screen.dart';
import 'tickets_screen.dart';

/// Khung chính: thanh tiêu đề (tên app, A−/A+/A++, Thông tin) ở trên,
/// hai tab "Tra Tàu" và "Vé Của Tôi" với thanh điều hướng luôn hiện ở dưới.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.repo, required this.settings, required this.search, required this.tickets});

  final JourneyRepository repo;
  final SettingsController settings;
  final JourneySearchController search;
  final TicketsController tickets;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  void _openInfo() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(settings: widget.settings, onInfo: _openInfo),
            Expanded(
              // Giữ nguyên trạng thái từng tab (kết quả tìm, vị trí cuộn) khi chuyển qua lại.
              child: IndexedStack(
                index: _tab,
                children: [
                  HomeScreen(repo: widget.repo, settings: widget.settings, search: widget.search),
                  TicketsScreen(controller: widget.tickets),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        // Nhãn tab đã lớn sẵn; giới hạn để thanh dưới không chiếm nửa màn hình.
        maxScaleFactor: 1.4,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.divider, width: 2)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _NavTab(
                        icon: Icons.search,
                        selectedIcon: Icons.search,
                        label: 'Tra Tàu',
                        selected: _tab == 0,
                        onTap: () => setState(() => _tab = 0),
                      ),
                    ),
                    Expanded(
                      child: _NavTab(
                        icon: Icons.confirmation_number_outlined,
                        selectedIcon: Icons.confirmation_number,
                        label: 'Vé Của Tôi',
                        selected: _tab == 1,
                        onTap: () => setState(() => _tab = 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primary : AppColors.inkMuted;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: selected ? AppColors.primary : Colors.transparent, width: 4),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? selectedIcon : icon, size: 28, color: fg),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
