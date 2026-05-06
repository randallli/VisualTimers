import 'timer_event.dart';
import 'timer_side_effect.dart';
import 'timer_state.dart';
import 'timer_step.dart';

abstract interface class TimerEngine {
  TimerStep next(TimerState current, TimerEvent event);
}

class DefaultTimerEngine implements TimerEngine {
  const DefaultTimerEngine();

  @override
  TimerStep next(TimerState current, TimerEvent event) {
    return switch (current) {
      Idle() => _idle(current, event),
      Running() => _running(current, event),
    };
  }

  // Explicit branches (no `_` catch-all) so that adding a new TimerEvent
  // variant breaks the build at every switch — preserves the OCP-style
  // closed-vocabulary guarantee called out in the spec's BLoC/SOLID notes.
  TimerStep _idle(Idle state, TimerEvent event) => switch (event) {
        DurationSelected(:final durationSec) => TimerStep(Idle(durationSec)),
        Started(:final durationSec, :final startedAt) => TimerStep(Running(
            startedAt: startedAt,
            durationSec: durationSec,
            elapsedMs: 0,
            finishFired: false,
            isPaused: false,
          )),
        Ticked() => TimerStep(state),
        AppResumed() => TimerStep(state),
        Paused() => TimerStep(state),
        Resumed() => TimerStep(state),
        ResetRequested() => TimerStep(state),
      };

  TimerStep _running(Running state, TimerEvent event) => switch (event) {
        Ticked(:final at) => _advance(state, at),
        AppResumed(:final at) => _advance(state, at),
        Paused(:final at) => _pause(state, at),
        Resumed(:final at) => _resume(state, at),
        ResetRequested() => TimerStep(Idle(state.durationSec)),
        DurationSelected() => TimerStep(state), // ignored mid-run
        Started() => TimerStep(state), // ignored mid-run
      };

  /// Elapsed ms at the given instant, or the pause snapshot if paused.
  int _elapsedAt(Running state, DateTime at) {
    if (state.isPaused) return state.pausedElapsedMs ?? state.elapsedMs;
    return at.difference(state.startedAt).inMilliseconds;
  }

  TimerStep _advance(Running state, DateTime at) {
    if (state.isPaused) return TimerStep(state);
    final elapsedMs = _elapsedAt(state, at);
    final crossedZero = !state.finishFired && elapsedMs >= state.durationSec * 1000;
    final nextState = state.copyWith(
      elapsedMs: elapsedMs,
      finishFired: state.finishFired || crossedZero,
    );
    return TimerStep(nextState, crossedZero ? const [FinishReached()] : const []);
  }

  TimerStep _pause(Running state, DateTime pausedAt) {
    // No isPaused guard needed: _elapsedAt returns the existing snapshot when
    // already paused, so re-running this against a paused state is a no-op rewrite.
    final elapsedMs = _elapsedAt(state, pausedAt);
    return TimerStep(state.copyWith(
      isPaused: true,
      pausedElapsedMs: elapsedMs,
      elapsedMs: elapsedMs,
    ));
  }

  TimerStep _resume(Running state, DateTime resumedAt) {
    if (!state.isPaused) return TimerStep(state);
    // Shift startedAt forward by the pause duration so elapsed math continues from pausedElapsedMs.
    final pausedElapsedMs = state.pausedElapsedMs ?? state.elapsedMs;
    final newStartedAt = resumedAt.subtract(Duration(milliseconds: pausedElapsedMs));
    return TimerStep(Running(
      startedAt: newStartedAt,
      durationSec: state.durationSec,
      elapsedMs: pausedElapsedMs,
      finishFired: state.finishFired,
      isPaused: false,
    ));
  }
}
