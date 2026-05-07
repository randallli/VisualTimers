import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/wall_clock.dart';
import '../../domain/timer/timer_engine.dart';
import '../../domain/timer/timer_event.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';

typedef Ticker = Stream<DateTime> Function();

class TimerBloc extends Bloc<TimerEvent, TimerState> {
  TimerBloc({
    required TimerEngine engine,
    required WallClock clock,
    required Ticker ticker,
    required int initialDurationSec,
  })  : _engine = engine,
        _clock = clock,
        _ticker = ticker,
        super(Idle(initialDurationSec)) {
    on<TimerEvent>((event, emit) {
      final step = _engine.next(state, event);
      if (step.next != state) emit(step.next);
      for (final sideEffect in step.sideEffects) {
        _sideEffects.add(sideEffect);
      }
      _syncTickerForState(step.next);
    });
  }

  final TimerEngine _engine;
  final WallClock _clock;
  final Ticker _ticker;
  // Broadcast controllers have no buffer — listeners only see events that
  // arrive AFTER they subscribe. Do not add() to this controller from inside
  // the constructor; it is only safe to forward side-effects from event
  // handlers, after consumers have had a chance to subscribe.
  final StreamController<TimerSideEffect> _sideEffects =
      StreamController<TimerSideEffect>.broadcast();
  StreamSubscription<DateTime>? _tickSub;

  Stream<TimerSideEffect> get sideEffects => _sideEffects.stream;

  /// Subscribe to the injected ticker while Running; cancel otherwise.
  void _syncTickerForState(TimerState nextState) {
    final shouldRun = nextState is Running && !nextState.isPaused;
    if (shouldRun && _tickSub == null) {
      _tickSub = _ticker().listen((now) => add(Ticked(now)));
    } else if (!shouldRun && _tickSub != null) {
      _tickSub!.cancel();
      _tickSub = null;
    }
  }

  /// Convenience: poke a tick using the injected wall clock — useful from lifecycle code.
  void pokeTick() => add(Ticked(_clock.now()));

  @override
  Future<void> close() async {
    await _tickSub?.cancel();
    await _sideEffects.close();
    await super.close();
  }
}
