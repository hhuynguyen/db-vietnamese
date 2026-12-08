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
}
