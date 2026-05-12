import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/rive_failure_report.dart';
import 'package:visual_timer/presentation/timer/rive_failure_detail_screen.dart';

void main() {
  group('RiveFailureDetailScreen', () {
    group('RiveLoadFailed', () {
      testWidgets('displays asset path and error message', (tester) async {
        final report = RiveLoadFailed('sand.riv', errorMessage: 'parse error');
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        expect(find.text('sand.riv'), findsWidgets);
        expect(find.text('parse error'), findsOneWidget);
        expect(find.byIcon(Icons.check_circle), findsNothing);
        expect(find.byIcon(Icons.cancel), findsNothing);
      });

      testWidgets('displays "No further detail available" when no errorMessage', (tester) async {
        final report = RiveLoadFailed('sand.riv');
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        expect(find.text('sand.riv'), findsWidgets);
        expect(find.text('No further detail available'), findsOneWidget);
      });

      testWidgets('has AppBar with "Timer animation problem" title', (tester) async {
        final report = RiveLoadFailed('sand.riv');
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        expect(find.text('Timer animation problem'), findsOneWidget);
      });
    });

    group('RiveContractViolation', () {
      testWidgets('displays 5 contract member rows in canonical order', (tester) async {
        final report = RiveContractViolation('sand.riv', const ['progress', 'overtime', 'paused', 'finish', 'reset']);
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        // All 5 missing → all 5 cancel icons
        expect(find.byIcon(Icons.cancel), findsNWidgets(5));
        expect(find.byIcon(Icons.check_circle), findsNothing);

        // Rows appear in canonical order
        final textFinder = find.byType(Text);
        final allText = tester.widgetList<Text>(textFinder).map((w) => (w.data ?? '')).toList();
        final memberTexts = allText.where((t) => ['progress', 'overtime', 'paused', 'finish', 'reset'].contains(t)).toList();
        expect(memberTexts, equals(['progress', 'overtime', 'paused', 'finish', 'reset']));
      });

      testWidgets('displays only missing members as cancel, others as check_circle', (tester) async {
        final report = RiveContractViolation('sand.riv', const ['finish']);
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        // One missing → 1 cancel, 4 check_circle
        expect(find.byIcon(Icons.cancel), findsOneWidget);
        expect(find.byIcon(Icons.check_circle), findsNWidgets(4));

        // Cancel row contains 'finish'
        final cancelTile = find.ancestor(
          of: find.byIcon(Icons.cancel),
          matching: find.byType(ListTile),
        );
        expect(find.descendant(of: cancelTile, matching: find.text('finish')), findsOneWidget);
      });

      testWidgets('displays progress and overtime both as missing', (tester) async {
        final report = RiveContractViolation('sand.riv', const ['progress', 'overtime']);
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        expect(find.byIcon(Icons.cancel), findsNWidgets(2));
        expect(find.byIcon(Icons.check_circle), findsNWidgets(3));

        // Both names appear
        expect(find.text('progress'), findsOneWidget);
        expect(find.text('overtime'), findsOneWidget);
      });

      testWidgets('rows appear in canonical order regardless of input order', (tester) async {
        // Input order: reset, progress, finish
        final report = RiveContractViolation('sand.riv', const ['reset', 'progress', 'finish']);
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        // Read rows in tree order
        final textFinder = find.byType(Text);
        final allText = tester.widgetList<Text>(textFinder).map((w) => (w.data ?? '')).toList();
        final memberTexts = allText.where((t) => ['progress', 'overtime', 'paused', 'finish', 'reset'].contains(t)).toList();

        // Should be canonical order, not input order
        // Input was: reset, progress, finish
        // Canonical is: progress, finish, reset (and others)
        expect(memberTexts, containsAll(['progress', 'finish', 'reset']));
        // Verify progress comes before finish and reset
        expect(memberTexts.indexOf('progress'), lessThan(memberTexts.indexOf('finish')));
        expect(memberTexts.indexOf('finish'), lessThan(memberTexts.indexOf('reset')));
      });

      testWidgets('has AppBar with "Timer animation problem" title', (tester) async {
        final report = RiveContractViolation('sand.riv', const ['finish']);
        await tester.pumpWidget(
          MaterialApp(
            home: RiveFailureDetailScreen(report: report),
          ),
        );

        expect(find.text('Timer animation problem'), findsOneWidget);
      });
    });
  });
}
