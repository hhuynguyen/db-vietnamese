import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/api/proxy_api_client.dart';
import 'data/local/preferences_store.dart';
import 'data/location/location_service.dart';
import 'data/repositories/demo_journey_repository.dart';
import 'data/repositories/journey_repository.dart';
import 'data/repositories/transitous_journey_repository.dart';
import 'data/tickets/ticket_store.dart';
import 'services/db_gleis_service.dart';
import 'state/settings_controller.dart';
import 'state/tickets_controller.dart';

/// --dart-define=DEMO=true: dùng dữ liệu mẫu, không cần mạng.
const demoMode = bool.fromEnvironment('DEMO');

/// --dart-define=PROXY_URL=http://...: đi qua backend proxy thay vì gọi thẳng Transitous.
const proxyUrl = String.fromEnvironment('PROXY_URL');

/// Mặc định app gọi thẳng Transitous (không cần máy tính bật proxy).
JourneyRepository makeRepository() {
  if (demoMode) return DemoJourneyRepository();
  if (proxyUrl.isNotEmpty) return ProxyJourneyRepository(ProxyApiClient(baseUrl: proxyUrl));
  return TransitousJourneyRepository();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Bản web: bật cây semantics ngay để trình đọc màn hình (và kiểm thử tự động) dùng được.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final store = await PreferencesStore.open();
  final settings = SettingsController(store);
  final repo = makeRepository();
  final tickets = TicketsController(await LocalTicketStore.open())..load();
  runApp(
    TauDucApp(
      repo: repo,
      settings: settings,
      tickets: tickets,
      location: const GeolocatorLocationService(),
      gleisService: demoMode ? null : DbGleisService(),
    ),
  );
}
