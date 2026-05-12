import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/core/rive_contract_check.dart';

void main() {
  group('RiveContractProbe abstraction', () {
    test('missingContractMembers returns empty list when all five present', () {
      final probe = _FakeProbe.allPresent();
      final missing = missingContractMembers(probe);
      expect(missing, isEmpty);
    });

    test('missingContractMembers returns progress only when only progress missing', () {
      final probe = _FakeProbe(
        hasProgressNumber: false,
        hasOvertimeNumber: true,
        hasPausedBoolean: true,
        hasFinishTrigger: true,
        hasResetTrigger: true,
      );
      final missing = missingContractMembers(probe);
      expect(missing, equals(['progress']));
    });

    test('missingContractMembers returns in canonical order when multiple missing', () {
      final probe = _FakeProbe(
        hasProgressNumber: false,
        hasOvertimeNumber: true,
        hasPausedBoolean: true,
        hasFinishTrigger: false,
        hasResetTrigger: true,
      );
      final missing = missingContractMembers(probe);
      expect(missing, equals(['progress', 'finish']));
    });

    test('missingContractMembers returns all five in canonical order when all missing', () {
      final probe = _FakeProbe.allMissing();
      final missing = missingContractMembers(probe);
      expect(
        missing,
        equals(['progress', 'overtime', 'paused', 'finish', 'reset']),
      );
    });

    test('probe is queried exactly once per contract name', () {
      final probe = _FakeProbe.allPresent();
      missingContractMembers(probe);
      expect(probe.progressQueryCount, equals(1));
      expect(probe.overtimeQueryCount, equals(1));
      expect(probe.pausedQueryCount, equals(1));
      expect(probe.finishQueryCount, equals(1));
      expect(probe.resetQueryCount, equals(1));
    });
  });
}

class _FakeProbe implements RiveContractProbe {
  _FakeProbe({
    required this.hasProgressNumber,
    required this.hasOvertimeNumber,
    required this.hasPausedBoolean,
    required this.hasFinishTrigger,
    required this.hasResetTrigger,
  });

  factory _FakeProbe.allPresent() => _FakeProbe(
    hasProgressNumber: true,
    hasOvertimeNumber: true,
    hasPausedBoolean: true,
    hasFinishTrigger: true,
    hasResetTrigger: true,
  );

  factory _FakeProbe.allMissing() => _FakeProbe(
    hasProgressNumber: false,
    hasOvertimeNumber: false,
    hasPausedBoolean: false,
    hasFinishTrigger: false,
    hasResetTrigger: false,
  );

  final bool hasProgressNumber;
  final bool hasOvertimeNumber;
  final bool hasPausedBoolean;
  final bool hasFinishTrigger;
  final bool hasResetTrigger;

  int progressQueryCount = 0;
  int overtimeQueryCount = 0;
  int pausedQueryCount = 0;
  int finishQueryCount = 0;
  int resetQueryCount = 0;

  @override
  bool hasNumber(String name) {
    if (name == 'progress') {
      progressQueryCount++;
      return hasProgressNumber;
    }
    if (name == 'overtime') {
      overtimeQueryCount++;
      return hasOvertimeNumber;
    }
    return false;
  }

  @override
  bool hasBoolean(String name) {
    if (name == 'paused') {
      pausedQueryCount++;
      return hasPausedBoolean;
    }
    return false;
  }

  @override
  bool hasTrigger(String name) {
    if (name == 'finish') {
      finishQueryCount++;
      return hasFinishTrigger;
    }
    if (name == 'reset') {
      resetQueryCount++;
      return hasResetTrigger;
    }
    return false;
  }
}
