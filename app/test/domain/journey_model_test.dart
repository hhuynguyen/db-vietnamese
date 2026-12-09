import 'package:flutter_test/flutter_test.dart';
import 'package:tau_duc/domain/models/journey.dart';
import 'package:tau_duc/domain/vi_text.dart';

import '../support/fakes.dart';

void main() {
  final result = JourneyResult.fromJson(loadFixture());

  test('đọc được dữ liệu chuẩn hóa từ proxy', () {
    expect(result.journeys.length, 4);
    expect(result.sourceText, contains('Transitous'));
    expect(result.disclaimer, isNotEmpty);
  });

  test('chuyến trễ: giờ dự kiến vs thực tế, đổi đường ray, chuyển tàu gấp', () {
    final j = result.journeys.first;
    expect(j.status, JourneyStatus.delayed);
    expect(j.departure.delayMin, 12);
    expect(delayDetailText(j.departure), 'Dự kiến 14:12 thay vì 14:00 (+12 phút)');
    expect(j.trackChanged, isTrue);
    expect(j.firstTransit!.from.track, '7');
    expect(j.firstTransit!.from.plannedTrack, '4');
    expect(j.tightTransfer, isTrue);
    expect(j.criticalTransfer!.minutes, 3);
    expect(transferWarningText(j.criticalTransfer!), contains('chỉ còn 3 phút'));
    expect(j.needsAlternative, isTrue);
  });

  test('chuyến bị hủy', () {
    final j = result.journeys[1];
    expect(j.status, JourneyStatus.cancelled);
    expect(statusText(j), 'Hủy chuyến (Zugausfall)');
  });

  test('câu chữ tiếng Việt kèm thuật ngữ tiếng Đức', () {
    expect(trackText('4'), 'Đường ray 4 (Gleis 4)');
    expect(delayBadgeText(12), 'Trễ 12 phút (Verspätung)');
    expect(transfersText(0), 'Đi thẳng, không đổi tàu');
    expect(transfersText(2), 'Đổi tàu 2 lần (Umstieg)');
    expect(durationText(45), '45 phút');
    expect(durationText(125), '2 giờ 5 phút');
  });

  test('nhận diện chặng FlixBus / COACH so với tàu hỏa', () {
    StopPoint stop(String name) => StopPoint(
      name: name,
      time: const TimePoint(
        planned: null,
        actual: null,
        plannedText: '10:00',
        actualText: '10:00',
        delayMin: 0,
        realtime: false,
      ),
    );
    Leg leg({required String mode, String? line, String? agency}) => Leg(
      kind: LegKind.transit,
      mode: mode,
      modeLabel: mode,
      durationMin: 60,
      from: stop('A'),
      to: stop('B'),
      line: line,
      agency: agency,
    );

    final coach = leg(mode: 'COACH', line: 'FlixBus 042', agency: 'FlixBus');
    final busFlix = leg(mode: 'BUS', line: 'N12', agency: 'FlixBus DACH');
    final ice = leg(mode: 'HIGHSPEED_RAIL', line: 'ICE 504', agency: 'DB Fernverkehr AG');
    final flixTrain = leg(mode: 'LONG_DISTANCE', line: 'FLX 20', agency: 'FlixTrain');

    expect(coach.isFlixBus, isTrue);
    expect(busFlix.isFlixBus, isTrue);
    expect(ice.isFlixBus, isFalse);
    expect(flixTrain.isFlixBus, isFalse);
    expect(flixTrain.isFlixTrain, isTrue);
    expect(flixTrain.isFlix, isTrue);
    expect(coach.isFlix, isTrue);
    expect(ice.isFlix, isFalse);

    Journey wrap(List<Leg> legs) => Journey(
      id: 'j',
      departure: stop('A').time,
      arrival: stop('B').time,
      durationMin: 60,
      transfersCount: 0,
      status: JourneyStatus.onTime,
      hasRealtime: false,
      trackChanged: false,
      tightTransfer: false,
      transfers: const [],
      legs: legs,
      lines: const [],
    );

    expect(wrap([coach]).usesFlixBus, isTrue);
    expect(wrap([ice, busFlix]).usesFlixBus, isTrue);
    expect(wrap([ice, flixTrain]).usesFlixBus, isFalse);
    expect(wrap([ice, flixTrain]).usesFlix, isTrue);
    expect(wrap([coach]).usesFlix, isTrue);
    expect(wrap([ice]).usesFlix, isFalse);

    final ic = leg(mode: 'REGIONAL_RAIL', line: 'IC 2012', agency: 'DB Fernverkehr AG');
    final ec = leg(mode: 'RAIL', line: 'EC 8', agency: 'DB Fernverkehr AG');
    final re = leg(mode: 'REGIONAL_RAIL', line: 'RE 1', agency: 'DB Regio');
    final s6 = leg(mode: 'SUBURBAN', line: 'S6');
    final u35 = leg(mode: 'SUBWAY', line: 'U35');

    expect(ice.isFastTrain, isTrue);
    expect(ic.isFastTrain, isTrue);
    expect(ec.isFastTrain, isTrue);
    expect(re.isFastTrain, isFalse);
    expect(s6.isFastTrain, isFalse);
    expect(u35.isFastTrain, isFalse);

    expect(wrap([u35, ice, s6]).usesFastTrain, isTrue);
    expect(wrap([u35, re, s6]).usesFastTrain, isFalse);

    final sevRe1 = Leg(
      kind: LegKind.transit,
      mode: 'BUS',
      modeLabel: 'Xe buýt (Bus)',
      durationMin: 60,
      from: stop('Mülheim Hbf'),
      to: stop('Köln Hbf'),
      line: 'RE1',
    );
    final sevPrefixed = Leg(
      kind: LegKind.transit,
      mode: 'BUS',
      modeLabel: 'Xe buýt (Bus)',
      durationMin: 60,
      from: stop('A'),
      to: stop('B'),
      line: 'SEV RE1',
    );
    final bus354 = Leg(
      kind: LegKind.transit,
      mode: 'BUS',
      modeLabel: 'Xe buýt (Bus)',
      durationMin: 20,
      from: stop('A'),
      to: stop('B'),
      line: '354',
    );
    final busSb37 = Leg(
      kind: LegKind.transit,
      mode: 'BUS',
      modeLabel: 'Xe buýt (Bus)',
      durationMin: 20,
      from: stop('A'),
      to: stop('B'),
      line: 'SB37',
    );

    expect(sevRe1.isSev, isTrue);
    expect(sevRe1.displayLine, 'SEV RE1');
    expect(sevRe1.displayModeLabel, 'Xe buýt thay thế tàu (SEV)');
    expect(sevRe1.trackFallbackLabel, 'Bến xe SEV');

    expect(sevPrefixed.isSev, isTrue);
    expect(sevPrefixed.displayLine, 'SEV RE1');

    expect(bus354.isSev, isFalse);
    expect(bus354.displayLine, '354');
    expect(bus354.trackFallbackLabel, 'Bến xe buýt');

    expect(busSb37.isSev, isFalse);
    expect(busSb37.displayLine, 'SB37');
    expect(busSb37.trackFallbackLabel, 'Bến xe buýt');

    expect(re.isSev, isFalse);
    expect(re.displayLine, 'RE 1');
    expect(re.trackFallbackLabel, isNull);
  });

  test('hiện ngày tháng năm khi giờ tàu khác ngày hiện tại theo giờ Đức', () {
    TimePoint tp(DateTime utc) => TimePoint(
      planned: utc,
      actual: utc,
      plannedText: '00:00',
      actualText: '00:00',
      delayMin: 0,
      realtime: false,
    );
    Journey journeyAt(DateTime depUtc, DateTime arrUtc) => Journey(
      id: 'j',
      departure: tp(depUtc),
      arrival: tp(arrUtc),
      durationMin: 60,
      transfersCount: 0,
      status: JourneyStatus.onTime,
      hasRealtime: false,
      trackChanged: false,
      tightTransfer: false,
      transfers: const [],
      legs: const [],
      lines: const [],
    );

    // 23:54 giờ Đức ngày 08.12.2026 (= 22:54 UTC)
    final now = DateTime.utc(2026, 12, 8, 22, 54);

    // Cùng ngày 08.12 (14:00 -> 15:00 giờ Đức) -> null
    expect(
      journeyDateLabel(journeyAt(DateTime.utc(2026, 12, 8, 13, 0), DateTime.utc(2026, 12, 8, 14, 0)), now: now),
      isNull,
    );
    // Qua nửa đêm sang ngày 09.12 (00:47 -> 04:15 giờ Đức) -> "09.12.2026"
    expect(
      journeyDateLabel(journeyAt(DateTime.utc(2026, 12, 8, 23, 47), DateTime.utc(2026, 12, 9, 3, 15)), now: now),
      '09.12.2026',
    );
    // Đi hôm nay 08.12 (23:50 giờ Đức), đến ngày mai 09.12 (00:40 giờ Đức) -> "đến 09.12.2026"
    expect(
      journeyDateLabel(journeyAt(DateTime.utc(2026, 12, 8, 22, 50), DateTime.utc(2026, 12, 8, 23, 40)), now: now),
      'đến 09.12.2026',
    );
    // Đi ngày 09.12 (23:30 giờ Đức), đến ngày 10.12 (01:10 giờ Đức) -> "09.12.2026 → 10.12.2026"
    expect(
      journeyDateLabel(journeyAt(DateTime.utc(2026, 12, 9, 22, 30), DateTime.utc(2026, 12, 10, 0, 10)), now: now),
      '09.12.2026 → 10.12.2026',
    );
  });
}
