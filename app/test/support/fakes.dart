import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tau_duc/data/local/preferences_store.dart';
import 'package:tau_duc/data/location/location_service.dart';
import 'package:tau_duc/data/repositories/journey_repository.dart';
import 'package:tau_duc/data/tickets/ticket_store.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/domain/models/station.dart';
import 'package:tau_duc/domain/models/ticket.dart';
import 'package:tau_duc/domain/models/transit_group.dart';
import 'package:tau_duc/state/settings_controller.dart';
import 'package:tau_duc/state/tickets_controller.dart';

Map<String, dynamic> loadFixture() =>
    jsonDecode(File('test/fixtures/journeys.json').readAsStringSync()) as Map<String, dynamic>;

class FakeRepo implements JourneyRepository {
  int journeyCalls = 0;
  Set<TransitGroup> lastModes = const {};
  bool lastExcludeFlixBus = false;
  Station? lastFrom;
  DateTime? lastTime;
  String? lastCursor;
  bool lastForceRefresh = false;
  int stationSearches = 0;
  JourneyResult? nextResult;

  @override
  Future<List<Station>> searchStations(String query) async {
    stationSearches++;
    return [
      Station(name: 'Frankfurt (Main) Flughafen Fernbahnhof', id: 'ffm-air', city: 'Frankfurt am Main'),
      Station(name: query, id: 'id-$query'),
    ];
  }

  @override
  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
    bool excludeFlixBus = false,
    bool forceRefresh = false,
  }) async {
    journeyCalls++;
    lastModes = modes;
    lastExcludeFlixBus = excludeFlixBus;
    lastFrom = from;
    lastTime = time;
    lastCursor = cursor;
    lastForceRefresh = forceRefresh;
    return nextResult ?? JourneyResult.fromJson(loadFixture());
  }
}

Future<SettingsController> makeSettings([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsController(await PreferencesStore.open());
}

/// Mở lại cài đặt từ bộ nhớ hiện có (giả lập khởi động lại app).
Future<SettingsController> reopenSettings() async => SettingsController(await PreferencesStore.open());

/// Kho vé trong bộ nhớ: không đụng tới ổ đĩa hay plugin.
class FakeTicketStore implements TicketStore {
  List<Ticket> saved = [];
  final deleted = <String>[];

  @override
  Future<List<Ticket>> load() async => saved;

  @override
  Future<String> importImage(String sourcePath, String id) async => sourcePath;

  @override
  Future<String> importBytes(Uint8List bytes, String ext, String id) async => 'bytes_$id$ext';

  @override
  Future<void> save(List<Ticket> tickets) async => saved = [...tickets];

  @override
  Future<void> deleteImage(String path) async => deleted.add(path);
}

TicketsController makeTickets() => TicketsController(FakeTicketStore());

/// GPS giả: trả vị trí cố định (mặc định gần Bochum Hbf) hoặc ném lỗi cho sẵn.
class FakeLocationService implements LocationService {
  FakeLocationService({this.lat = 51.478456, this.lon = 7.223512, this.error});
  double lat;
  double lon;
  LocationException? error;
  int calls = 0;
  final opened = <LocationFix>[];

  @override
  Future<Station> currentStation() async {
    calls++;
    final e = error;
    if (e != null) throw e;
    return Station.myLocation(lat, lon);
  }

  @override
  Future<bool> openSettings(LocationFix fix) async {
    opened.add(fix);
    return true;
  }
}
