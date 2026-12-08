import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tau_duc/data/local/preferences_store.dart';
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

  @override
  Future<List<Station>> searchStations(String query) async => [
    Station(name: 'Frankfurt (Main) Flughafen Fernbahnhof', id: 'ffm-air', city: 'Frankfurt am Main'),
    Station(name: query, id: 'id-$query'),
  ];

  @override
  Future<JourneyResult> findJourneys({
    required Station from,
    required Station to,
    DateTime? time,
    String? cursor,
    Set<TransitGroup> modes = const {},
  }) async {
    journeyCalls++;
    lastModes = modes;
    return JourneyResult.fromJson(loadFixture());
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
  Future<void> save(List<Ticket> tickets) async => saved = [...tickets];

  @override
  Future<void> deleteImage(String path) async => deleted.add(path);
}

TicketsController makeTickets() => TicketsController(FakeTicketStore());
