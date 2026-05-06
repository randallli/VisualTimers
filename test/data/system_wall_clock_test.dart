import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/data/system_wall_clock.dart';

void main() {
  test('SystemWallClock.now returns a recent DateTime', () {
    final before = DateTime.now();
    final clock = SystemWallClock();
    final reading = clock.now();
    final after = DateTime.now();
    expect(reading.isBefore(before), isFalse);
    expect(reading.isAfter(after), isFalse);
  });
}
