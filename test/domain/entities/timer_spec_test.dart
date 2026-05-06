import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/entities/timer_spec.dart';

void main() {
  test('TimerSpec is value-equal by id+name+rivAssetPath+artboard', () {
    const a = TimerSpec(id: 'sand', name: 'Sand', rivAssetPath: 'assets/rive/sand.riv');
    const b = TimerSpec(id: 'sand', name: 'Sand', rivAssetPath: 'assets/rive/sand.riv');
    const c = TimerSpec(id: 'candle', name: 'Candle', rivAssetPath: 'assets/rive/candle.riv');
    expect(a, equals(b));
    expect(a, isNot(equals(c)));
  });
}
