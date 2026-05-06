import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_engine.dart';
import 'package:visual_timer/domain/timer/timer_event.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';

void main() {
  final engine = const DefaultTimerEngine();
  final t0 = DateTime(2026, 5, 5, 12);

  group('Idle', () {
    test('DurationSelected updates Idle.durationSec', () {
      final step = engine.next(const Idle(60), const DurationSelected(120));
      expect(step.next, const Idle(120));
      expect(step.sideEffects, isEmpty);
    });

    test('Started transitions Idle → Running with elapsed 0', () {
      final step = engine.next(const Idle(60), Started(durationSec: 60, startedAt: t0));
      expect(step.next, isA<Running>());
      final r = step.next as Running;
      expect(r.startedAt, t0);
      expect(r.durationSec, 60);
      expect(r.elapsedMs, 0);
      expect(r.finishFired, isFalse);
      expect(r.isPaused, isFalse);
    });

    test('Ticked in Idle is a no-op', () {
      final state = const Idle(60);
      expect(engine.next(state, Ticked(t0)).next, same(state));
    });

    test('AppResumed in Idle is a no-op', () {
      final state = const Idle(60);
      expect(engine.next(state, AppResumed(t0)).next, same(state));
    });

    test('DurationSelected mid-Running is ignored', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 5000,
        finishFired: false,
        isPaused: false,
      );
      expect(engine.next(r, const DurationSelected(120)).next, r);
    });
  });

  group('Running — Ticked', () {
    Running running({int elapsed = 0, bool finishFired = false, int dur = 60}) =>
        Running(
          startedAt: t0,
          durationSec: dur,
          elapsedMs: elapsed,
          finishFired: finishFired,
          isPaused: false,
        );

    test('updates elapsedMs from wall clock', () {
      final step = engine.next(running(), Ticked(t0.add(const Duration(seconds: 5))));
      expect((step.next as Running).elapsedMs, 5000);
      expect(step.sideEffects, isEmpty);
    });

    test('zero crossing emits exactly one FinishReached', () {
      final step = engine.next(running(), Ticked(t0.add(const Duration(seconds: 60))));
      final r = step.next as Running;
      expect(r.elapsedMs, 60000);
      expect(r.finishFired, isTrue);
      expect(step.sideEffects, [isA<FinishReached>()]);
    });

    test('subsequent ticks past zero do not re-emit FinishReached', () {
      final afterFinish = running(elapsed: 60000, finishFired: true);
      final step = engine.next(afterFinish, Ticked(t0.add(const Duration(seconds: 75))));
      final r = step.next as Running;
      expect(r.elapsedMs, 75000);
      expect(r.finishFired, isTrue);
      expect(step.sideEffects, isEmpty);
    });

    test('Ticked is ignored while paused (elapsedMs unchanged)', () {
      final paused = running().copyWith(isPaused: true, pausedElapsedMs: 10000);
      final step = engine.next(paused, Ticked(t0.add(const Duration(seconds: 30))));
      expect((step.next as Running).elapsedMs, paused.elapsedMs);
    });

    test('Started while Running is ignored (no restart mid-run)', () {
      final r = running(elapsed: 5000);
      final step = engine.next(
        r,
        Started(durationSec: 120, startedAt: t0.add(const Duration(seconds: 1))),
      );
      expect(step.next, r);
      expect(step.sideEffects, isEmpty);
    });
  });

  group('Running — Pause / Resume', () {
    test('Paused freezes elapsedMs and records pausedElapsedMs', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, Paused(t0.add(const Duration(seconds: 10))));
      final next = step.next as Running;
      expect(next.isPaused, isTrue);
      expect(next.elapsedMs, 10000);
      expect(next.pausedElapsedMs, 10000);
    });

    test('Paused while already paused is idempotent', () {
      final alreadyPaused = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: true,
        pausedElapsedMs: 10000,
      );
      final step = engine.next(alreadyPaused, Paused(t0.add(const Duration(seconds: 30))));
      final next = step.next as Running;
      expect(next.isPaused, isTrue);
      expect(next.elapsedMs, 10000);
      expect(next.pausedElapsedMs, 10000);
    });

    test('Resumed while not paused is a no-op', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 5000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, Resumed(t0.add(const Duration(seconds: 5))));
      expect(step.next, r);
      expect(step.sideEffects, isEmpty);
    });

    test('Resumed shifts startedAt so wall-clock math continues from the pause point', () {
      final paused = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: true,
        pausedElapsedMs: 10000,
      );
      // Pretend 5 wall-seconds elapsed while paused; resume at t0 + 15s.
      final resumeAt = t0.add(const Duration(seconds: 15));
      final step = engine.next(paused, Resumed(resumeAt));
      final r = step.next as Running;
      expect(r.isPaused, isFalse);
      expect(r.pausedElapsedMs, isNull);
      // After Resume, a tick at resumeAt should report elapsedMs == 10000 (no progress during pause).
      final tick = engine.next(r, Ticked(resumeAt));
      expect((tick.next as Running).elapsedMs, 10000);
    });
  });

  group('Reset', () {
    test('ResetRequested from Running returns Idle preserving durationSec', () {
      final r = Running(
        startedAt: t0,
        durationSec: 180,
        elapsedMs: 50000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, const ResetRequested());
      expect(step.next, const Idle(180));
    });

    test('ResetRequested from Idle is a no-op', () {
      final step = engine.next(const Idle(60), const ResetRequested());
      expect(step.next, const Idle(60));
    });
  });

  group('AppResumed', () {
    test('recomputes elapsed from wall clock', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 5000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, AppResumed(t0.add(const Duration(seconds: 30))));
      expect((step.next as Running).elapsedMs, 30000);
      expect(step.sideEffects, isEmpty);
    });

    test('zero-crossing during background fires FinishReached on resume', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 30000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, AppResumed(t0.add(const Duration(seconds: 90))));
      final next = step.next as Running;
      expect(next.elapsedMs, 90000);
      expect(next.finishFired, isTrue);
      expect(step.sideEffects, [isA<FinishReached>()]);
    });

    test('AppResumed after finishFired does not re-emit FinishReached', () {
      final afterFinish = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 60000,
        finishFired: true,
        isPaused: false,
      );
      final step = engine.next(afterFinish, AppResumed(t0.add(const Duration(seconds: 120))));
      final next = step.next as Running;
      expect(next.elapsedMs, 120000);
      expect(next.finishFired, isTrue);
      expect(step.sideEffects, isEmpty);
    });

    test('AppResumed when paused does not advance elapsed', () {
      final paused = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: true,
        pausedElapsedMs: 10000,
      );
      final step = engine.next(paused, AppResumed(t0.add(const Duration(hours: 1))));
      expect((step.next as Running).elapsedMs, 10000);
    });
  });
}
