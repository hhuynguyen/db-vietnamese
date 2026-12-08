import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/api/proxy_api_client.dart';
import 'data/local/preferences_store.dart';
import 'data/location/location_service.dart';
import 'data/repositories/demo_journey_repository.dart';
import 'data/repositories/journey_repository.dart';
import 'data/tickets/ticket_store.dart';
import 'state/settings_controller.dart';
import 'state/tickets_controller.dart';

/// --dart-define=DEMO=true: dùng dữ liệu mẫu, không cần proxy/mạng.
const demoMode = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Bản web: bật cây semantics ngay để trình đọc màn hình (và kiểm thử tự động) dùng được.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final store = await PreferencesStore.open();
  final settings = SettingsController(store);
  final JourneyRepository repo = demoMode ? DemoJourneyRepository() : ProxyJourneyRepository(ProxyApiClient());
  final tickets = TicketsController(await LocalTicketStore.open())..load();
  runApp(TauDucApp(repo: repo, settings: settings, tickets: tickets, location: const GeolocatorLocationService()));
}
