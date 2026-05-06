import 'timer_side_effect.dart';
import 'timer_state.dart';

class TimerStep {
  const TimerStep(this.next, [this.sideEffects = const []]);
  final TimerState next;
  final List<TimerSideEffect> sideEffects;
}
