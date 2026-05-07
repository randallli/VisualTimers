import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/core/wall_clock.dart';
import 'package:visual_timer/domain/timer/timer_engine.dart';
import 'package:visual_timer/domain/timer/timer_event.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';
import 'package:visual_timer/presentation/timer/timer_bloc.dart';

class _FakeClock implements WallClock {
  _FakeClock(this.value);
  DateTime value;
  @override
  DateTime now() => value;
}

/// Awaits the next state matching [predicate] on [stream].
///
/// `Stream.firstWhere` subscribes synchronously, so it is safe to call this
/// *after* `bloc.add(...)`: bloc dispatch runs on a later microtask, by which
/// time the listener is attached. For pre-subscription patterns (multiple
/// blocs being kicked off in sequence), construct the future before `add`.
Future<TimerState> _nextStateWhere(
  Stream<TimerState> stream,
  bool Function(TimerState) predicate,
) =>
    stream.firstWhere(predicate);

void main() {
  final t0 = DateTime(2026, 5, 5, 12);

  group('TimerBloc', () {
    late _FakeClock clock;
    late StreamController<DateTime> ticks;

    setUp(() {
      clock = _FakeClock(t0);
      ticks = StreamController<DateTime>.broadcast();
    });

    tearDown(() => ticks.close());

    TimerBloc build({int initialDuration = 60}) {
      final bloc = TimerBloc(
        engine: const DefaultTimerEngine(),
        clock: clock,
        ticker: () => ticks.stream,
        initialDurationSec: initialDuration,
      );
      addTearDown(bloc.close);
      return bloc;
    }

    test('starts in Idle with provided duration', () {
      final bloc = build();
      expect(bloc.state, const Idle(60));
    });

    test('Started transitions to Running and ticks advance elapsed', () async {
      final bloc = build();
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);
      ticks.add(t0.add(const Duration(seconds: 5)));
      final advanced = await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.elapsedMs == 5000,
      );
      expect((advanced as Running).elapsedMs, 5000);
    });

    test('FinishReached side-effect emitted exactly once on zero crossing',
        () async {
      final bloc = build();
      final received = <TimerSideEffect>[];
      final sub = bloc.sideEffects.listen(received.add);
      addTearDown(sub.cancel);

      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);

      ticks.add(t0.add(const Duration(seconds: 60)));
      await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.elapsedMs >= 60000,
      );
      ticks.add(t0.add(const Duration(seconds: 75)));
      await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.elapsedMs >= 75000,
      );

      expect(received.whereType<FinishReached>().length, 1);
    });

    test('Pause cancels ticker; Resume re-subscribes and ticks advance',
        () async {
      final bloc = build();
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);

      bloc.add(Paused(t0.add(const Duration(seconds: 2))));
      final paused = await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.isPaused,
      ) as Running;
      expect(paused.isPaused, isTrue);

      // Ticks delivered while paused must not advance elapsed — the bloc
      // should have unsubscribed from the ticker.
      ticks.add(t0.add(const Duration(seconds: 10)));
      await pumpEventQueue();
      expect((bloc.state as Running).elapsedMs, paused.elapsedMs);

      bloc.add(Resumed(t0.add(const Duration(seconds: 20))));
      await _nextStateWhere(bloc.stream, (s) => s is Running && !s.isPaused);

      ticks.add(t0.add(const Duration(seconds: 25)));
      await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && !s.isPaused && s.elapsedMs > paused.elapsedMs,
      );
    });

    test('ResetRequested returns to Idle', () async {
      final bloc = build();
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);

      bloc.add(const ResetRequested());
      final back = await _nextStateWhere(bloc.stream, (s) => s is Idle);
      expect(back, const Idle(60));
    });

    test('pokeTick uses injected clock to advance Running', () async {
      final bloc = build();
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);

      clock.value = t0.add(const Duration(seconds: 7));
      bloc.pokeTick();
      final advanced = await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.elapsedMs == 7000,
      );
      expect((advanced as Running).elapsedMs, 7000);
    });

    test('AppResumed advances elapsed using event timestamp', () async {
      final bloc = build();
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await _nextStateWhere(bloc.stream, (s) => s is Running);

      bloc.add(AppResumed(t0.add(const Duration(seconds: 12))));
      final advanced = await _nextStateWhere(
        bloc.stream,
        (s) => s is Running && s.elapsedMs == 12000,
      );
      expect((advanced as Running).elapsedMs, 12000);
    });

    test('close() closes sideEffects stream', () async {
      final bloc = build();
      var done = false;
      final sub = bloc.sideEffects.listen(
        (_) {},
        onDone: () => done = true,
      );
      addTearDown(sub.cancel);

      await bloc.close();
      await pumpEventQueue();
      expect(done, isTrue);
    });

    test('DurationSelected updates Idle.durationSec', () async {
      final bloc = build(initialDuration: 60);
      bloc.add(const DurationSelected(120));
      final updated = await _nextStateWhere(
        bloc.stream,
        (s) => s is Idle && s.durationSec == 120,
      );
      expect(updated, const Idle(120));
    });

    test('Ticked while Idle emits no state and produces no side-effects',
        () async {
      final bloc = build();
      final emittedStates = <TimerState>[];
      final emittedSideEffects = <TimerSideEffect>[];
      final stateSub = bloc.stream.listen(emittedStates.add);
      final sideEffectSub = bloc.sideEffects.listen(emittedSideEffects.add);
      addTearDown(stateSub.cancel);
      addTearDown(sideEffectSub.cancel);

      bloc.add(Ticked(t0.add(const Duration(seconds: 5))));
      await pumpEventQueue();

      expect(emittedStates, isEmpty);
      expect(emittedSideEffects, isEmpty);
      expect(bloc.state, const Idle(60));
    });

    test('two TimerBloc instances run independently', () async {
      final bloc1 = build(initialDuration: 60);
      final ticks2 = StreamController<DateTime>.broadcast();
      addTearDown(ticks2.close);
      final bloc2 = TimerBloc(
        engine: const DefaultTimerEngine(),
        clock: clock,
        ticker: () => ticks2.stream,
        initialDurationSec: 30,
      );
      addTearDown(bloc2.close);

      final bloc1Running = _nextStateWhere(bloc1.stream, (s) => s is Running);
      final bloc2Running = _nextStateWhere(bloc2.stream, (s) => s is Running);
      bloc1.add(Started(durationSec: 60, startedAt: t0));
      bloc2.add(Started(durationSec: 30, startedAt: t0));
      await bloc1Running;
      await bloc2Running;

      final bloc1Advanced = _nextStateWhere(
        bloc1.stream,
        (s) => s is Running && s.elapsedMs == 5000,
      );
      final bloc2Advanced = _nextStateWhere(
        bloc2.stream,
        (s) => s is Running && s.elapsedMs == 10000,
      );
      ticks.add(t0.add(const Duration(seconds: 5)));
      ticks2.add(t0.add(const Duration(seconds: 10)));
      await bloc1Advanced;
      await bloc2Advanced;

      expect((bloc1.state as Running).elapsedMs, 5000);
      expect((bloc2.state as Running).elapsedMs, 10000);
    });
  });
}
