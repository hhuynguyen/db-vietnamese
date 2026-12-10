import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tau_duc/data/repositories/journey_repository.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/domain/models/station.dart';
import 'package:tau_duc/domain/models/transit_group.dart';
import 'package:tau_duc/models/gleis_info.dart';
import 'package:tau_duc/services/db_gleis_service.dart';
import 'package:tau_duc/state/journey_search_controller.dart';

void main() {
  test('GleisInfo.fromJson đọc đúng số ray, đổi ray và số phút trễ', () {
    final normal = GleisInfo.fromJson({
      'plannedGleis': '4',
      'actualGleis': '4',
      'isChanged': false,
      'delayMinutes': 0,
    });
    expect(normal.plannedGleis, '4');
    expect(normal.actualGleis, '4');
    expect(normal.effectiveGleis, '4');
    expect(normal.isChanged, isFalse);
    expect(normal.delayMinutes, 0);

    final changed = GleisInfo.fromJson({
      'plannedGleis': '3',
      'actualGleis': '5',
      'delayMinutes': 7,
    });
    expect(changed.effectiveGleis, '5');
    expect(changed.isChanged, isTrue);
    expect(changed.delayMinutes, 7);

    final snake = GleisInfo.fromJson({
      'planned_gleis': '3',
      'actual_gleis': '5',
      'is_changed': true,
      'delay_minutes': 4,
    });
    expect(snake.plannedGleis, '3');
    expect(snake.actualGleis, '5');
    expect(snake.effectiveGleis, '5');
    expect(snake.isChanged, isTrue);
    expect(snake.delayMinutes, 4);
  });

  group('DbGleisService.fetchGleis', () {
    test('gửi đúng URL, cache 60 giây trong RAM và gọi lại khi hết hạn', () async {
      final calls = <Uri>[];
      var now = DateTime.utc(2026, 12, 9, 0, 0, 0);
      final svc = DbGleisService(
        baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev/',
        now: () => now,
        client: MockClient((req) async {
          calls.add(req.url);
          return http.Response(
            jsonEncode({'plannedGleis': '4', 'actualGleis': '4', 'isChanged': false, 'delayMinutes': 0}),
            200,
          );
        }),
      );

      final first = await svc.fetchGleis(evaNumber: '8000261', trainName: 'RE 30');
      expect(first?.effectiveGleis, '4');
      expect(calls.single.toString(), 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev/api/gleis?eva=8000261&train=RE%2030');

      now = now.add(const Duration(seconds: 30));
      final cached = await svc.fetchGleis(evaNumber: '8000261', trainName: 'RE 30');
      expect(cached?.effectiveGleis, '4');
      expect(calls.length, 1);

      now = now.add(const Duration(seconds: 31));
      await svc.fetchGleis(evaNumber: '8000261', trainName: 'RE 30');
      expect(calls.length, 2);
    });

    test('trả về null an toàn khi lỗi HTTP, lỗi mạng hoặc quá thời gian 3.5 giây', () async {
      final err500 = DbGleisService(
        baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
        client: MockClient((_) async => http.Response('error', 500)),
      );
      expect(await err500.fetchGleis(evaNumber: '8000261', trainName: 'RE 30'), isNull);

      final netErr = DbGleisService(
        baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
        client: MockClient((_) async => throw Exception('network down')),
      );
      expect(await netErr.fetchGleis(evaNumber: '8000261', trainName: 'RE 30'), isNull);

      final timedOut = DbGleisService(
        baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
        timeout: const Duration(milliseconds: 20),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      expect(await timedOut.fetchGleis(evaNumber: '8000261', trainName: 'RE 30'), isNull);
    });
  });

  test('enrichJourney bổ sung ray thiếu và đánh dấu đổi ray từ proxy', () async {
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({'plannedGleis': '3', 'actualGleis': '5', 'isChanged': true, 'delayMinutes': 4}),
          200,
        );
      }),
    );

    const tp = TimePoint(
      planned: null,
      actual: null,
      plannedText: '06:54',
      actualText: '06:54',
      delayMin: 0,
      realtime: false,
    );
    const journey = Journey(
      id: 'j1',
      departure: tp,
      arrival: tp,
      durationMin: 18,
      transfersCount: 0,
      status: JourneyStatus.onTime,
      hasRealtime: false,
      trackChanged: false,
      tightTransfer: false,
      transfers: [],
      legs: [
        Leg(
          kind: LegKind.transit,
          mode: 'REGIONAL_RAIL',
          modeLabel: 'Tàu vùng',
          durationMin: 18,
          line: 'RE30',
          from: StopPoint(name: 'Gießen Bahnhof', time: tp, stopId: 'de:8000124'),
          to: StopPoint(name: 'Friedberg (Hessen)', time: tp),
        ),
      ],
      lines: ['RE30'],
    );

    final updated = await svc.enrichJourney(journey);
    expect(updated.legs.single.from.track, '5');
    expect(updated.legs.single.from.plannedTrack, '3');
    expect(updated.legs.single.from.trackChanged, isTrue);
    expect(updated.trackChanged, isTrue);
  });

  test('gửi thêm tên ga và giờ khởi hành để Worker phân giải ga không có EVA 7 số', () async {
    Uri? sent;
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((req) async {
        sent = req.url;
        return http.Response(
          jsonEncode({'planned_gleis': '3', 'actual_gleis': '3', 'is_changed': false}),
          200,
        );
      }),
    );

    final info = await svc.fetchGleis(
      evaNumber: 'de-DELFI_de:05911:100',
      trainName: 'RE3',
      stationName: 'Bochum Hbf',
      departureTime: DateTime.utc(2026, 12, 9, 2, 17, 45),
    );
    expect(info?.effectiveGleis, '3');
    expect(sent?.queryParameters['eva'], '8000041');
    expect(sent?.queryParameters['station'], 'Bochum Hbf');
    expect(sent?.queryParameters['time'], '2026-12-09T02:17:00.000Z');
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('tự động quy đổi mã EVA 7 số cho hơn 8.000 ga Đức từ asset và tên ga biến thể', () async {
    final sentEvas = <String?>[];
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((req) async {
        sentEvas.add(req.url.queryParameters['eva']);
        return http.Response(jsonEncode({'planned_gleis': '4', 'actual_gleis': '4', 'is_changed': false}), 200);
      }),
    );

    await svc.fetchGleis(evaNumber: 'de-DELFI_de:03101:1', trainName: 'RE70', stationName: 'Braunschweig Hauptbahnhof');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:05770:1', trainName: 'RE6', stationName: 'Bad Oeynhausen Bahnhof/ZOB');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:05770:2', trainName: 'RE78', stationName: 'Bad Oeynhausen, Bf/ZOB');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:07315:100', trainName: 'RB26', stationName: 'Mainz, Hauptbahnhof');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:05315:100', trainName: 'RE9', stationName: 'Köln Messe/Deutz Bf');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:03404:100', trainName: 'RE2', stationName: 'Osnabrück Hbf');
    await svc.fetchGleis(evaNumber: 'de-DELFI_de:03101:2', trainName: 'RB40', stationName: 'Peine');

    expect(sentEvas, ['8000049', '8000732', '8000732', '8000240', '8003368', '8000294', '8004760']);
  });

  test('tự động tra EVA bằng GPS và IFOPT khi tên vùng/liên minh khác với tên DB', () async {
    final sentEvas = <String?>[];
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((req) async {
        sentEvas.add(req.url.queryParameters['eva']);
        return http.Response(jsonEncode({'planned_gleis': '2', 'actual_gleis': '2', 'is_changed': false}), 200);
      }),
    );

    // Tên theo liên minh VBB ("S Charlottenburg Bhf (Berlin)") khớp DB "Berlin-Charlottenburg" (8010403) qua GPS & tên.
    await svc.fetchGleis(
      evaNumber: 'de-VBB_12345',
      trainName: 'S5',
      stationName: 'S Charlottenburg Bhf (Berlin)',
      lat: 52.5048,
      lon: 13.3037,
    );

    // Khớp IFOPT "de:06412:1" -> Frankfurt(M)Hauptwache (8006692).
    await svc.fetchGleis(
      evaNumber: 'de-DELFI_de:06412:1:0:1',
      trainName: 'S1',
      stationName: 'Hauptwache',
      stopId: 'de-DELFI_de:06412:1:0:1',
    );

    expect(sentEvas, ['8010403', '8006692']);
  });

  test('gộp các request fetchGleis trùng (eva, train, giờ) đang chạy thành 1 HTTP request', () async {
    var calls = 0;
    final gate = Completer<void>();
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((_) async {
        calls++;
        await gate.future;
        return http.Response(jsonEncode({'plannedGleis': '6', 'actualGleis': '6', 'isChanged': false}), 200);
      }),
    );

    final f1 = svc.fetchGleis(
      evaNumber: '8000261',
      trainName: 'RE 30',
      departureTime: DateTime.utc(2026, 12, 9, 8, 15),
    );
    final f2 = svc.fetchGleis(
      evaNumber: '8000261',
      trainName: 'RE 30',
      departureTime: DateTime.utc(2026, 12, 9, 8, 15),
    );

    // Đợi hai Future chạm tới bước gửi HTTP (sau _resolveEva) rồi mở cổng.
    await Future<void>.delayed(const Duration(milliseconds: 10));
    gate.complete();

    final results = await Future.wait([f1, f2]);
    expect(calls, 1);
    expect(results[0]?.effectiveGleis, '6');
    expect(results[1]?.effectiveGleis, '6');
  });

  test('giới hạn số request HTTP đồng thời theo maxConcurrent và chạy hết toàn bộ', () async {
    var active = 0;
    var maxActive = 0;
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      maxConcurrent: 2,
      client: MockClient((req) async {
        active++;
        if (active > maxActive) maxActive = active;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        active--;
        final train = req.url.queryParameters['train'] ?? '';
        return http.Response(
          jsonEncode({'plannedGleis': train.substring(train.length - 1), 'actualGleis': train.substring(train.length - 1)}),
          200,
        );
      }),
    );

    final results = await Future.wait([
      for (var i = 1; i <= 5; i++) svc.fetchGleis(evaNumber: '8000261', trainName: 'RE $i'),
    ]);

    expect(maxActive, lessThanOrEqualTo(2));
    expect(maxActive, 2);
    expect(results.map((e) => e?.effectiveGleis).toList(), ['1', '2', '3', '4', '5']);
  });

  test('JourneySearchController cập nhật dần từng chuyến và applyUpdatedJourney đồng bộ theo id', () async {
    const tp = TimePoint(
      planned: null,
      actual: null,
      plannedText: '09:00',
      actualText: '09:00',
      delayMin: 0,
      realtime: false,
    );
    Journey makeJourney(String id, String line) => Journey(
      id: id,
      departure: tp,
      arrival: tp,
      durationMin: 20,
      transfersCount: 0,
      status: JourneyStatus.onTime,
      hasRealtime: false,
      trackChanged: false,
      tightTransfer: false,
      transfers: const [],
      legs: [
        Leg(
          kind: LegKind.transit,
          mode: 'REGIONAL_RAIL',
          modeLabel: 'Tàu vùng',
          durationMin: 20,
          line: line,
          from: const StopPoint(name: 'Bochum Hbf', time: tp, stopId: 'de:8000041'),
          to: const StopPoint(name: 'Essen Hbf', time: tp, stopId: 'de:8000098'),
        ),
      ],
      lines: [line],
    );

    final gate2 = Completer<void>();
    final svc = DbGleisService(
      baseUrl: 'https://bahn-gleis-proxy.nguyenhhuy0703.workers.dev',
      client: MockClient((req) async {
        final train = req.url.queryParameters['train'];
        if (train == 'RE2') {
          await gate2.future;
          return http.Response(jsonEncode({'plannedGleis': '8', 'actualGleis': '8'}), 200);
        }
        return http.Response(jsonEncode({'plannedGleis': '3', 'actualGleis': '3'}), 200);
      }),
    );

    final controller = JourneySearchController(
      _StubJourneyRepo([makeJourney('j1', 'RE1'), makeJourney('j2', 'RE2')]),
      gleisService: svc,
    )
      ..from = const Station(name: 'Bochum Hbf', id: '8000041')
      ..to = const Station(name: 'Essen Hbf', id: '8000098');

    final snapshots = <List<String?>>[];
    controller.addListener(() {
      if (controller.journeys.isNotEmpty) {
        snapshots.add([for (final j in controller.journeys) j.legs.single.from.track]);
      }
    });

    await controller.search();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.journeys[0].legs.single.from.track, '3');
    expect(controller.journeys[1].legs.single.from.track, isNull);

    gate2.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.journeys[1].legs.single.from.track, '8');
    expect(snapshots.any((s) => s[0] == '3' && s[1] == null), isTrue);

    final manuallyUpdated = makeJourney('j1', 'RE1').copyWith(
      legs: [
        controller.journeys[0].legs.single.copyWith(
          from: controller.journeys[0].legs.single.from.copyWithTrack(track: '9', plannedTrack: '3', trackChanged: true),
        ),
      ],
      trackChanged: true,
    );
    controller.applyUpdatedJourney(manuallyUpdated);
    expect(controller.journeys[0].legs.single.from.track, '9');
    expect(controller.journeys[0].trackChanged, isTrue);
  });
}

class _StubJourneyRepo implements JourneyRepository {
  _StubJourneyRepo(this._journeys);
  final List<Journey> _journeys;

  @override
  Future<List<Station>> searchStations(String query) async => const [];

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
    return JourneyResult(
      journeys: _journeys,
      sourceText: 'test',
      disclaimer: 'test',
      fetchedAt: DateTime.utc(2026, 12, 9, 9, 0),
    );
  }
}
