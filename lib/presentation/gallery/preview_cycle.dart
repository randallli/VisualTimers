import 'dart:async';

import '../../domain/timer/timer_state.dart';

typedef DelayFn = Future<void> Function(Duration duration);

/// Simulates the timer lifecycle visually for gallery cards.
/// Total duration ~8s: idle dwell (300ms) → countdown 6s → finish (300ms dwell) → overtime ramp 2s → done.
class PreviewCycle {
  PreviewCycle({DelayFn? delay}) : _delay = delay ?? Future<void>.delayed;

  final DelayFn _delay;

  Stream<TimerState> states({DateTime? startedAt}) async* {
    final startTime = startedAt ?? DateTime(2026, 5, 5);
    yield const Idle(60);
    await _delay(const Duration(milliseconds: 300));
    // Countdown: emit progress samples ~30fps for 6s.
    const countdownDurationMs = 6000;
    const tickIntervalMs = 33;
    const fullDurationMs = 60000;
    for (var cycleElapsedMs = 0;
        cycleElapsedMs <= countdownDurationMs;
        cycleElapsedMs += tickIntervalMs) {
      yield Running(
        startedAt: startTime,
        durationSec: 60,
        elapsedMs:
            (cycleElapsedMs / countdownDurationMs * fullDurationMs).round(),
        finishFired: false,
        isPaused: false,
      );
      await _delay(const Duration(milliseconds: tickIntervalMs));
    }
    // Finish dwell.
    yield Running(
      startedAt: startTime,
      durationSec: 60,
      elapsedMs: fullDurationMs,
      finishFired: true,
      isPaused: false,
    );
    await _delay(const Duration(milliseconds: 300));
    // Overtime ramp 2s.
    const overtimeDurationMs = 2000;
    for (var overtimeElapsedMs = 0;
        overtimeElapsedMs <= overtimeDurationMs;
        overtimeElapsedMs += tickIntervalMs) {
      yield Running(
        startedAt: startTime,
        durationSec: 60,
        elapsedMs: fullDurationMs + overtimeElapsedMs,
        finishFired: true,
        isPaused: false,
      );
      await _delay(const Duration(milliseconds: tickIntervalMs));
    }
  }
}
