import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tau_duc/core/app_info.dart';
import 'package:tau_duc/data/api/proxy_api_client.dart';
import 'package:tau_duc/data/repositories/transitous_journey_repository.dart';
import 'package:tau_duc/data/transitous/aliases.dart';
import 'package:tau_duc/data/transitous/berlin_time.dart';
import 'package:tau_duc/data/transitous/normalize.dart';
import 'package:tau_duc/data/transitous/transitous_client.dart';
import 'package:tau_duc/domain/models/station.dart';
import 'package:tau_duc/domain/models/transit_group.dart';

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync()) as Map<String, dynamic>;

/// Bỏ khóa có giá trị null (JS bỏ hẳn khóa undefined khi chuyển sang JSON).
Object? _strip(Object? v) => switch (v) {
  Map m => {
    for (final e in m.entries)
      if (e.value != null) e.key: _strip(e.value),
  },
  List l => [for (final x in l) _strip(x)],
  _ => v,
};

/// Trả JSON dạng UTF-8 như máy chủ thật (http.Response(String) mặc định Latin-1).
http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});

void main() {
  test('chuẩn hóa trong app cho kết quả giống hệt proxy (dữ liệu Transitous thật)', () {
    final dart = _strip(jsonDecode(jsonEncode(normalizePlan(_read('plan_real.json')))));
    final node = _strip(_read('plan_real_expected.json'));
    expect(dart, node);
  });

  test('giờ Đức: đổi giờ mùa hè/đông đúng ngày', () {
    expect(berlinTime('2026-03-29T00:59:00Z'), '01:59'); // còn giờ mùa đông (UTC+1)
    expect(berlinTime('2026-03-29T01:00:00Z'), '03:00'); // sang giờ mùa hè (UTC+2)
    expect(berlinTime('2026-10-25T00:59:00Z'), '02:59');
    expect(berlinTime('2026-10-25T01:00:00Z'), '02:00');
    expect(berlinTime('2026-12-08T13:12:00Z'), '14:12');
    expect(berlinDate('2026-12-31T23:30:00Z'), '2027-01-01');
  });

  test('gợi ý tên ga tiếng Việt/không dấu sang tiếng Đức', () {
    expect(toGermanQuery('ga trung tâm Muenchen'), 'München Hbf');
    expect(toGermanQuery('Koeln main station'), 'Köln Hbf');
    expect(toGermanQuery('sân bay Frankfurt'), 'Flughafen Frankfurt');
  });

  test('loại phương tiện -> transitModes (luôn bỏ COACH)', () {
    final allModes = transitModesFor(TransitGroup.values.toSet())!.split(',');
    expect(allModes, isNot(contains('COACH')));
    expect(allModes, containsAll(['HIGHSPEED_RAIL', 'REGIONAL_RAIL', 'SUBWAY', 'BUS']));
    expect(transitModesFor({TransitGroup.fast}), 'HIGHSPEED_RAIL,LONG_DISTANCE,NIGHT_RAIL');
    final localWithoutFlix = transitModesFor({TransitGroup.local})!.split(',');
    expect(localWithoutFlix, isNot(contains('COACH')));
    expect(localWithoutFlix, containsAll(['SUBWAY', 'TRAM', 'BUS', 'FERRY']));
    final noFast = transitModesFor({TransitGroup.regional, TransitGroup.local})!.split(',');
    expect(noFast, isNot(contains('RAIL')));
    expect(noFast, isNot(contains('HIGHSPEED_RAIL')));
    expect(noFast, isNot(contains('LONG_DISTANCE')));
    expect(noFast, isNot(contains('NIGHT_RAIL')));
  });

  test('normalizePlan tự động loại bỏ FlixBus và FlixTrain', () {
    final out = normalizePlan({
      'itineraries': [
        {
          'startTime': '2026-12-08T10:00:00Z',
          'endTime': '2026-12-08T12:00:00Z',
          'duration': 7200,
          'legs': [
            {
              'mode': 'LONG_DISTANCE',
              'routeShortName': 'FLX 20',
              'agencyName': 'FlixTrain',
              'duration': 7200,
              'from': {'name': 'Berlin Hbf'},
              'to': {'name': 'Köln Hbf'},
            },
          ],
        },
        {
          'startTime': '2026-12-08T10:00:00Z',
          'endTime': '2026-12-08T13:00:00Z',
          'duration': 10800,
          'legs': [
            {
              'mode': 'COACH',
              'routeShortName': '042',
              'agencyName': 'FlixBus',
              'duration': 10800,
              'from': {'name': 'Berlin ZOB'},
              'to': {'name': 'Köln'},
            },
          ],
        },
        {
          'startTime': '2026-12-08T10:00:00Z',
          'endTime': '2026-12-08T14:00:00Z',
          'duration': 14400,
          'legs': [
            {
              'mode': 'HIGHSPEED_RAIL',
              'routeShortName': 'ICE 540',
              'agencyName': 'DB Fernverkehr AG',
              'duration': 14400,
              'from': {'name': 'Berlin Hbf'},
              'to': {'name': 'Köln Hbf'},
            },
          ],
        },
      ],
    });
    final journeys = out['journeys'] as List;
    expect(journeys.length, 1);
    expect((journeys.single as Map)['lines'], ['ICE 540']);
  });

  test('bổ sung tên thành phố khi trạm chỉ ghi "Hauptbahnhof" dựa vào mã AGS hoặc city', () {
    expect(
      qualifyGenericStationName('Hauptbahnhof', stopId: 'de-DELFI_de:08111:6118:0:1'),
      'Stuttgart Hauptbahnhof',
    );
    expect(
      qualifyGenericStationName('Karlsruhe Hauptbahnhof', stopId: 'de-DELFI_de:08212:100'),
      'Karlsruhe Hauptbahnhof',
    );
    expect(
      normalizeStation({
        'id': 'de-DELFI_de:08111:6118',
        'name': 'Hauptbahnhof',
        'areas': [
          {'name': 'Stuttgart', 'default': true},
        ],
        'lat': 48.78,
        'lon': 9.18,
        'country': 'DE',
      })['name'],
      'Stuttgart Hauptbahnhof',
    );
  });

  test('lấy đường ray từ description khi track và scheduledTrack trống', () {
    Map<String, dynamic> legWithDesc({String? track, String? scheduledTrack, String? desc}) => normalizeLeg({
      'mode': 'REGIONAL_RAIL',
      'routeShortName': 'RE 3',
      'duration': 1800,
      'from': {
        'name': 'Bochum Hbf',
        'description': desc,
        'track': track,
        'scheduledTrack': scheduledTrack,
      },
      'to': {'name': 'Düsseldorf Hbf'},
    });

    expect((legWithDesc(desc: 'Gleis 4')['from'] as Map)['track'], '4');
    expect((legWithDesc(desc: 'Bstg. 12a')['from'] as Map)['track'], '12a');
    expect((legWithDesc(desc: 'Gleis 6 D-G')['from'] as Map)['track'], '6 D-G');
    expect((legWithDesc(desc: 'Gleis 11  A-C')['from'] as Map)['track'], '11 A-C');
    expect((legWithDesc(desc: 'Gleis 9-10')['from'] as Map)['track'], isNull);
    expect((legWithDesc(track: '7', desc: 'Gleis 4')['from'] as Map)['track'], '7');
  });

  group('gọi thẳng Transitous', () {
    late List<http.Request> calls;
    late int failPlanWithStatus;

    TransitousJourneyRepository repo() => TransitousJourneyRepository(
      TransitousClient(
        client: MockClient((req) async {
          calls.add(req);
          if (req.url.path.endsWith('/v1/geocode')) {
            return _json([
              {'type': 'STOP', 'id': 'de:bo', 'name': 'Bochum Hbf', 'lat': 51.47, 'lon': 7.22, 'country': 'DE'},
              {'type': 'STOP', 'id': 'de:bo2', 'name': 'Bochum Hbf', 'lat': 51.47, 'lon': 7.22, 'country': 'DE'},
              {'type': 'STOP', 'id': 'nl:x', 'name': 'Bochum NL', 'country': 'NL'},
              {'type': 'ADDRESS', 'id': 'a', 'name': 'Bochumer Str.'},
            ]);
          }
          if (failPlanWithStatus > 0 && req.url.queryParameters['fromPlace'] == 'old-id') {
            return http.Response('{}', failPlanWithStatus);
          }
          return _json(_read('plan_real.json'));
        }),
      ),
    );

    setUp(() {
      calls = [];
      failPlanWithStatus = 0;
    });

    test('chỉ gọi api.transitous.org, kèm User-Agent định danh app', () async {
      final r = repo();
      final stations = await r.searchStations('Bochum');
      expect(stations.map((s) => s.name), ['Bochum Hbf']); // bỏ trùng tên, bỏ ga ngoài Đức, bỏ địa chỉ
      final res = await r.findJourneys(
        from: const Station(name: 'A', id: 'a'),
        to: const Station(name: 'B', id: 'b'),
      );
      expect(res.journeys, isNotEmpty);
      expect(res.sourceText, contains('Transitous'));
      for (final c in calls) {
        expect(c.url.host, 'api.transitous.org');
        expect(c.url.path, startsWith('/api/'));
        expect(c.headers['User-Agent'], AppInfo.userAgent);
      }
    });

    test('cùng tham số trong 60 giây: không gọi lại', () async {
      final r = repo();
      const a = Station(name: 'A', id: 'a'), b = Station(name: 'B', id: 'b');
      await r.findJourneys(from: a, to: b);
      await r.findJourneys(from: a, to: b);
      expect(calls.length, 1);
    });

    test('mã ga cũ bị từ chối thì thử lại bằng tọa độ', () async {
      failPlanWithStatus = 400;
      await repo().findJourneys(
        from: const Station(name: 'A', id: 'old-id', lat: 48.1, lon: 11.5),
        to: const Station(name: 'B', id: 'b'),
      );
      expect(calls.map((c) => c.url.queryParameters['fromPlace']), ['old-id', '48.1,11.5']);
    });

    test('máy chủ lỗi: thử lại 1 lần rồi báo tiếng Việt', () async {
      failPlanWithStatus = 503;
      await expectLater(
        repo().findJourneys(
          from: const Station(name: 'A', id: 'old-id'),
          to: const Station(name: 'B', id: 'b'),
        ),
        throwsA(isA<AppException>().having((e) => e.message, 'message', busyMessage)),
      );
      expect(calls.length, 2);
    });

    test('vị trí hiện tại: gửi tọa độ, hiện "Vị trí hiện tại" thay cho START', () async {
      await repo().findJourneys(
        from: Station.myLocation(51.48, 7.22),
        to: const Station(name: 'B', id: 'b'),
      );
      expect(calls.single.url.queryParameters['fromPlace'], '51.48,7.22');
      expect(calls.single.url.query, isNot(contains('V%E1%BB%8B')));
    });
  });
}
