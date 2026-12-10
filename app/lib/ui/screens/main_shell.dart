import 'package:material_ui/material_ui.dart';

import '../../data/repositories/journey_repository.dart';
import '../../domain/models/journey.dart';
import '../../domain/vi_text.dart';
import '../../state/journey_search_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/tickets_controller.dart';
import '../navigation.dart';
import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import '../widgets/liquid_tab_bar.dart';
import 'about_screen.dart';
import 'home_screen.dart';
import 'ticket_viewer_screen.dart';
import 'tickets_screen.dart';

/// Khung chính chuẩn Apple HIG iOS 26 Liquid Glass:
/// - Thanh tiêu đề kính mờ ở trên.
/// - Hai tab "Tra Tàu" và "Vé Của Tôi" với Floating Tab Bar dạng viên thuốc nổi phía trên cạnh dưới.
/// - Thanh phụ kiện nổi `tabViewBottomAccessory` theo dõi chuyến tàu / vé ngay phía trên Tab Bar,
///   tự động thu gọn gọn gàng khi người dùng cuộn xuống.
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
  static const _tabs = [
    LiquidTabItem(
      icon: Icons.search_rounded,
      selectedIcon: Icons.search_rounded,
      label: 'Tra Tàu',
    ),
    LiquidTabItem(
      icon: Icons.confirmation_number_outlined,
      selectedIcon: Icons.confirmation_number_rounded,
      label: 'Vé Của Tôi',
    ),
  ];

  int _tab = 0;
  bool _barCollapsed = false;

  void _openInfo() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
  }

  void _selectTab(int index) {
    if (_tab == index && !_barCollapsed) return;
    setState(() {
      _tab = index;
      _barCollapsed = false;
    });
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification) {
      final pixels = notification.metrics.pixels;
      final maxExtent = notification.metrics.maxScrollExtent;
      if (pixels < 0 || pixels > maxExtent) return false;
      final delta = notification.scrollDelta ?? 0;

      if (pixels <= 24) {
        if (_barCollapsed) setState(() => _barCollapsed = false);
      } else if (delta > 8 && pixels > 56) {
        if (!_barCollapsed) setState(() => _barCollapsed = true);
      } else if (delta < -6) {
        if (_barCollapsed) setState(() => _barCollapsed = false);
      }
    }
    return false;
  }

  AppNavigator get _nav => AppNavigator(
    repo: widget.repo,
    settings: widget.settings,
    modes: widget.search.modes,
    excludeFlixBus: widget.search.excludeFlixBus,
    gleisService: widget.search.gleisService,
  );

  LiquidBottomAccessoryData _buildAccessory(BuildContext context) {
    final search = widget.search;
    final tickets = widget.tickets.tickets;

    if (search.journeys.isNotEmpty && search.from != null && search.to != null) {
      final j = search.journeys.first;
      final first = j.firstTransit;
      final line = first?.lineName.isNotEmpty == true ? first!.lineName : null;
      final track = first?.from.track;
      final status = statusText(j);
      final subtitle = track != null && track.isNotEmpty ? 'Cửa $track · $status' : status;
      final isAlert = j.status == JourneyStatus.cancelled ||
          j.status == JourneyStatus.missedTransfer ||
          j.status == JourneyStatus.delayed;
      final statusColor = isAlert
          ? AppColors.danger
          : (j.hasRealtime ? AppColors.ok : AppColors.inkMuted);

      void openDetail() {
        _nav.openDetails(
          context,
          j,
          from: search.from!,
          to: search.to!,
          onJourneyUpdated: search.applyUpdatedJourney,
        );
      }

      return LiquidBottomAccessoryData(
        icon: isAlert ? Icons.warning_amber_rounded : Icons.train_rounded,
        accentColor: isAlert ? AppColors.danger : AppColors.primary,
        title: '${j.departure.actualText} → ${j.arrival.actualText}${line != null ? ' · $line' : ''}',
        subtitle: subtitle,
        statusColor: statusColor,
        actionIcon: Icons.arrow_forward_rounded,
        actionTooltip: 'Xem chi tiết chuyến',
        onTap: openDetail,
        onAction: openDetail,
      );
    }

    if (tickets.isNotEmpty) {
      final ticket = tickets.first;
      void openTicket() {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TicketViewerScreen(ticket: ticket)));
      }

      return LiquidBottomAccessoryData(
        icon: Icons.confirmation_number_rounded,
        accentColor: AppColors.primary,
        title: ticket.title,
        subtitle: 'Mở sáng mã vé nhanh',
        statusColor: AppColors.ok,
        actionIcon: Icons.wb_sunny_outlined,
        actionTooltip: 'Mở sáng màn hình vé',
        onTap: openTicket,
        onAction: openTicket,
      );
    }

    final fromName = search.from?.name;
    final toName = search.to?.name;
    final title = fromName != null ? '$fromName → ${toName ?? 'Chọn ga đến'}' : 'Chuyến tàu sắp đi';
    final subtitle = search.canSearch ? 'Bấm để tra chuyến ngay' : 'Chọn ga đi & ga đến để theo dõi';

    return LiquidBottomAccessoryData(
      icon: Icons.directions_railway_rounded,
      accentColor: AppColors.primary,
      title: title,
      subtitle: subtitle,
      statusColor: AppColors.inkMuted,
      actionIcon: search.canSearch ? Icons.search_rounded : Icons.confirmation_number_outlined,
      actionTooltip: search.canSearch ? 'Tìm chuyến tàu' : 'Mở Vé Của Tôi',
      onTap: () {
        if (search.canSearch) {
          search.search();
        } else {
          _selectTab(0);
        }
      },
      onAction: () {
        if (search.canSearch) {
          search.search();
        } else {
          _selectTab(1);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                ListenableBuilder(
                  listenable: widget.search,
                  builder: (context, _) => AppHeader(
                    settings: widget.settings,
                    onInfo: _openInfo,
                    refreshing: widget.search.loading,
                    onRefresh: _tab == 0 && widget.search.from != null && widget.search.to != null
                        ? widget.search.refresh
                        : null,
                  ),
                ),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _handleScroll,
                    child: FloatingChromeInsets(
                      bottomPadding: 156,
                      // Giữ nguyên trạng thái từng tab (kết quả tìm, vị trí cuộn) khi chuyển qua lại.
                      child: IndexedStack(
                        index: _tab,
                        children: [
                          HomeScreen(repo: widget.repo, settings: widget.settings, search: widget.search),
                          TicketsScreen(controller: widget.tickets),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.search, widget.tickets]),
              builder: (context, _) => LiquidTabViewChrome(
                tabs: _tabs,
                selectedIndex: _tab,
                onSelectTab: _selectTab,
                collapsed: _barCollapsed,
                accessory: _buildAccessory(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
