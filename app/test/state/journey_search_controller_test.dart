import 'package:flutter_test/flutter_test.dart';
import 'package:tau_duc/domain/models/transit_group.dart';
import 'package:tau_duc/state/journey_search_controller.dart';

import '../support/fakes.dart';

void main() {
  test('JourneySearchController mặc định chọn đi tàu chậm (D-Ticket) và chuyển đổi được', () {
    final controller = JourneySearchController(FakeRepo());

    expect(controller.slowOnly, isTrue);
    expect(controller.modes, {TransitGroup.regional, TransitGroup.local});

    controller.setSlowOnly(false);
    expect(controller.slowOnly, isFalse);
    expect(controller.modes, TransitGroup.values.toSet());

    controller.setSlowOnly(true);
    expect(controller.slowOnly, isTrue);
    expect(controller.modes, {TransitGroup.regional, TransitGroup.local});
  });
}
