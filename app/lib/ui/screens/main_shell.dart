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
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoft,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.search, size: 30),
              selectedIcon: Icon(Icons.search, size: 30, color: AppColors.primary),
              label: 'Tra Tàu',
            ),
            NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined, size: 30),
              selectedIcon: Icon(Icons.confirmation_number, size: 30, color: AppColors.primary),
              label: 'Vé Của Tôi',
            ),
          ],
        ),
      ),
    );
  }
}
