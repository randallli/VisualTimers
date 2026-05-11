import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/core/rive_contract.dart';

void main() {
  group('Rive contract constants', () {
    test('kStateMachineName is exactly "OverTimer"', () {
      expect(kStateMachineName, equals('OverTimer'));
    });

    test('kVmPropertyProgress is exactly "progress"', () {
      expect(kVmPropertyProgress, equals('progress'));
    });

    test('kVmPropertyOvertime is exactly "overtime"', () {
      expect(kVmPropertyOvertime, equals('overtime'));
    });

    test('kVmPropertyPaused is exactly "paused"', () {
      expect(kVmPropertyPaused, equals('paused'));
    });

    test('kVmTriggerFinish is exactly "finish"', () {
      expect(kVmTriggerFinish, equals('finish'));
    });

    test('kVmTriggerReset is exactly "reset"', () {
      expect(kVmTriggerReset, equals('reset'));
    });
  });
}
