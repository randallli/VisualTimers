import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';
import 'package:visual_timer/presentation/gallery/preview_cycle.dart';

Future<void> _instantDelay(Duration _) async {}

void main() {
  test('emits Idle, countdown ramp, finish-fired dwell, then overtime ramp',
      () async {
    final cycle = PreviewCycle(delay: _instantDelay);
    final emitted = await cycle.states().toList();

    expect(emitted.first, isA<Idle>());

    final running = emitted.whereType<Running>().toList();
    expect(running, isNotEmpty);

    // First Running emission has not yet fired finish; elapsedMs starts at 0.
    expect(running.first.finishFired, isFalse);
    expect(running.first.elapsedMs, 0);

    // The countdown ramps elapsedMs up to fullDurationMs (60000).
    final countdownEmissions =
        running.takeWhile((state) => !state.finishFired).toList();
    expect(countdownEmissions.last.elapsedMs, lessThan(60000));
    expect(countdownEmissions.first.elapsedMs,
        lessThan(countdownEmissions.last.elapsedMs));

    // Once finish fires, every subsequent emission keeps finishFired true and
    // elapsedMs >= fullDurationMs (overtime ramp).
    final overtimeEmissions =
        running.skipWhile((state) => !state.finishFired).toList();
    expect(overtimeEmissions, isNotEmpty);
    expect(overtimeEmissions.first.elapsedMs, 60000);
    expect(overtimeEmissions.last.elapsedMs, greaterThan(60000));
    expect(overtimeEmissions.every((state) => state.finishFired), isTrue);
  });

  test('finishFired flips exactly once across the full cycle', () async {
    final cycle = PreviewCycle(delay: _instantDelay);
    final emitted = await cycle.states().toList();
    final running = emitted.whereType<Running>().toList();

    final transitions = <int>[];
    for (var i = 1; i < running.length; i++) {
      if (running[i - 1].finishFired != running[i].finishFired) {
        transitions.add(i);
      }
    }
    expect(transitions, hasLength(1),
        reason: 'finishFired must transition exactly once (false -> true)');
    expect(running[transitions.first - 1].finishFired, isFalse);
    expect(running[transitions.first].finishFired, isTrue);
  });
}
