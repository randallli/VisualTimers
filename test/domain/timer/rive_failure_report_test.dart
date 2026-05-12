import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/rive_failure_report.dart';

void main() {
  group('RiveFailureReport', () {
    group('RiveLoadFailed', () {
      test('stores assetPath and errorMessage', () {
        final report = RiveLoadFailed('sand.riv', errorMessage: 'parse error');
        expect(report.assetPath, equals('sand.riv'));
        expect(report.errorMessage, equals('parse error'));
      });

      test('errorMessage defaults to null', () {
        final report = RiveLoadFailed('sand.riv');
        expect(report.assetPath, equals('sand.riv'));
        expect(report.errorMessage, isNull);
      });

      test('supports const construction', () {
        const report = RiveLoadFailed('sand.riv', errorMessage: 'error');
        expect(report.assetPath, equals('sand.riv'));
        expect(report.errorMessage, equals('error'));
      });

      test('equality: two instances with same fields are equal', () {
        final report1 = RiveLoadFailed('sand.riv', errorMessage: 'error');
        final report2 = RiveLoadFailed('sand.riv', errorMessage: 'error');
        expect(report1, equals(report2));
        expect(report1.hashCode, equals(report2.hashCode));
      });

      test('inequality: different assetPath yields different equality', () {
        final report1 = RiveLoadFailed('sand.riv', errorMessage: 'error');
        final report2 = RiveLoadFailed('candle.riv', errorMessage: 'error');
        expect(report1, isNot(equals(report2)));
      });

      test('inequality: different errorMessage yields different equality', () {
        final report1 = RiveLoadFailed('sand.riv', errorMessage: 'error1');
        final report2 = RiveLoadFailed('sand.riv', errorMessage: 'error2');
        expect(report1, isNot(equals(report2)));
      });
    });

    group('RiveContractViolation', () {
      test('stores assetPath and unmodifiable missingMembers', () {
        final report = RiveContractViolation('sand.riv', const ['progress']);
        expect(report.assetPath, equals('sand.riv'));
        expect(report.missingMembers, equals(['progress']));
      });

      test('missingMembers is unmodifiable', () {
        final report = RiveContractViolation('sand.riv', const ['progress']);
        expect(
          () => report.missingMembers.add('overtime'),
          throwsUnsupportedError,
        );
      });

      test('supports const construction', () {
        const report = RiveContractViolation('sand.riv', ['progress', 'finish']);
        expect(report.assetPath, equals('sand.riv'));
        expect(report.missingMembers, equals(['progress', 'finish']));
      });

      test('equality: two instances with same fields are equal', () {
        final report1 = RiveContractViolation('sand.riv', const ['progress']);
        final report2 = RiveContractViolation('sand.riv', const ['progress']);
        expect(report1, equals(report2));
        expect(report1.hashCode, equals(report2.hashCode));
      });

      test('inequality: different assetPath yields different equality', () {
        final report1 = RiveContractViolation('sand.riv', const ['progress']);
        final report2 = RiveContractViolation('candle.riv', const ['progress']);
        expect(report1, isNot(equals(report2)));
      });

      test('inequality: different missingMembers yields different equality', () {
        final report1 = RiveContractViolation('sand.riv', const ['progress']);
        final report2 = RiveContractViolation('sand.riv', const ['finish']);
        expect(report1, isNot(equals(report2)));
      });
    });

    test('sealed type enforces exhaustive switch in pattern matching', () {
      // This test verifies that the sealed type works as expected.
      // A compiler error would be raised if this switch were non-exhaustive.
      final report1 = RiveLoadFailed('sand.riv');
      final report2 = RiveContractViolation('sand.riv', const ['progress']);

      // Pattern matching over sealed type.
      final result1 = switch (report1) {
        RiveLoadFailed() => 'load_failed',
        // ignore: dead_code
        RiveContractViolation() => 'contract_violation',
      };

      final result2 = switch (report2) {
        RiveLoadFailed() => 'load_failed',
        RiveContractViolation() => 'contract_violation',
      };

      expect(result1, equals('load_failed'));
      expect(result2, equals('contract_violation'));
    });
  });
}
