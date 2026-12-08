import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tau_duc/data/repositories/transitous_journey_repository.dart';
import 'package:tau_duc/domain/models/station.dart';

/// Gọi Transitous thật (cần Internet). Chạy tay, không chạy trong bộ test thường:
///   $env:LIVE=1; flutter test test/live
void main() {
  final live = Platform.environment['LIVE'] == '1';

  test('tìm ga và lộ trình thật: Bochum -> Köln', () async {
    final repo = TransitousJourneyRepository();
    final from = (await repo.searchStations('Bochum Hbf')).first;
    final to = (await repo.searchStations('Koeln Hbf')).first;
    // ignore: avoid_print
    print('Ga: ${from.name} (${from.id}) -> ${to.name} (${to.id})');
    final res = await repo.findJourneys(from: from, to: to);
    expect(res.journeys, isNotEmpty);
    for (final j in res.journeys) {
      final legs = j.legs.where((l) => !l.isWalk).map((l) => '${l.line} ${l.from.name} [${l.from.track}]');
      // ignore: avoid_print
      print('${j.departure.actualText} -> ${j.arrival.actualText}  ${legs.join(' | ')}');
    }

    final here = await repo.findJourneys(from: Station.myLocation(51.4785, 7.2235), to: to);
    expect(here.journeys.first.legs.first.from.name, Station.myLocationName);
  }, skip: live ? false : 'Đặt LIVE=1 để gọi Transitous thật');
}
