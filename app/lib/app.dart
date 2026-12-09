import 'package:material_ui/material_ui.dart';

import 'data/location/location_service.dart';
import 'data/repositories/journey_repository.dart';
import 'services/db_gleis_service.dart';
import 'state/journey_search_controller.dart';
import 'state/settings_controller.dart';
import 'state/tickets_controller.dart';
import 'ui/screens/main_shell.dart';
import 'ui/theme/app_theme.dart';

/// Hệ số chữ cuối cùng = cỡ chữ hệ thống × mức A-/A+/A++, giới hạn tối đa 2.2 để bố cục không vỡ.
const maxTextScale = 2.2;

class TauDucApp extends StatefulWidget {
  const TauDucApp({
    super.key,
    required this.repo,
    required this.settings,
    required this.tickets,
    this.location,
    this.gleisService,
  });
  final JourneyRepository repo;

  /// null: ẩn nút "Dùng vị trí hiện tại".
  final LocationService? location;
  final SettingsController settings;
  final TicketsController tickets;
  final DbGleisService? gleisService;

  @override
  State<TauDucApp> createState() => _TauDucAppState();
}

class _TauDucAppState extends State<TauDucApp> {
  late final JourneySearchController _search = JourneySearchController(
    widget.repo,
    location: widget.location,
    gleisService: widget.gleisService,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => MaterialApp(
        title: 'BahnVN',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.light,
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final system = mq.textScaler.scale(1);
          final factor = (system * widget.settings.fontLevel.factor).clamp(1.0, maxTextScale);
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(factor)),
            child: child!,
          );
        },
        home: MainShell(repo: widget.repo, settings: widget.settings, search: _search, tickets: widget.tickets),
      ),
    );
  }
}
