import 'package:fitsanny/pages/calendar/calendar_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('volume grid steps are round and reach the largest day', () {
    expect(volumeAxisStep(6400), 5000);
    expect(volumeAxisStep(8000), 5000);
    expect(volumeAxisStep(2000), 1000);
    expect(volumeAxisStep(190), 100);
    expect(volumeAxisStep(0.5), 0.25);
    for (final max in [1.0, 37.5, 999.0, 1001.0, 123456.0]) {
      expect(volumeAxisStep(max) * 2, greaterThanOrEqualTo(max));
    }
  });

  test('weight grid sits on multiples of 5 kg around the data', () {
    expect(weightAxis(56, 62), [55, 60, 65]);
    expect(weightAxis(60, 60), [60, 65]);
    expect(weightAxis(0, 0), [0, 5]);
    final wide = weightAxis(20, 140);
    expect(wide.length, lessThanOrEqualTo(5));
    expect(wide.last, greaterThanOrEqualTo(140));
  });

  test('taps map to the day drawn under them', () {
    // 44 px of labels, then 31 slots of 10 px.
    expect(chartDayAt(0, 354, 31), 1);
    expect(chartDayAt(49, 354, 31), 1);
    expect(chartDayAt(59, 354, 31), 2);
    expect(chartDayAt(354, 354, 31), 31);
  });
}
