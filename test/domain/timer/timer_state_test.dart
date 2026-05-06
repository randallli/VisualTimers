import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';

void main() {
  group('Running derived getters', () {
    final start = DateTime(2026, 5, 5, 12);
    Running r({int dur = 60, int elapsed = 0, bool paused = false, int? pausedAt}) =>
        Running(
          startedAt: start,
          durationSec: dur,
          elapsedMs: elapsed,
          finishFired: false,
          isPaused: paused,
          pausedElapsedMs: pausedAt,
        );

    test('progress clamps to [0,1]', () {
      expect(r(elapsed: 0).progress, 0.0);
      expect(r(elapsed: 30000).progress, closeTo(0.5, 1e-9));
      expect(r(elapsed: 60000).progress, 1.0);
      expect(r(elapsed: 120000).progress, 1.0);
    });

    test('remainingMs goes negative in overrun', () {
      expect(r(elapsed: 60000).remainingMs, 0);
      expect(r(elapsed: 75000).remainingMs, -15000);
    });

    test('overtimeSec is zero pre-finish, positive in overrun', () {
      expect(r(elapsed: 30000).overtimeSec, 0);
      expect(r(elapsed: 75000).overtimeSec, 15);
    });
  });
}
