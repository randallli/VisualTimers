import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/core/rive_contract_check.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';
import 'package:visual_timer/presentation/timer/rive_failure_detail_screen.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';
import 'package:visual_timer/presentation/timer/rive_timer_view.dart';

class _FakeController implements RiveTimerController {
  final List<double> progress = [];
  final List<double> overtime = [];
  final List<bool> paused = [];
  int finishes = 0;
  int resets = 0;

  @override
  void setProgress(double value) => progress.add(value);
  @override
  void setOvertime(double value) => overtime.add(value);
  @override
  void setPaused(bool value) => paused.add(value);
  @override
  void fireFinish() => finishes++;
  @override
  void fireReset() => resets++;
}

void main() {
  testWidgets('maps Running state to progress/overtime/paused properties', (tester) async {
    final ctrl = _FakeController();
    final effects = StreamController<TimerSideEffect>.broadcast();
    final state = ValueNotifier<TimerState>(const Idle(60));

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<TimerState>(
        valueListenable: state,
        builder: (_, currentState, _) => RiveTimerView(
          state: currentState,
          sideEffects: effects.stream,
          controllerFactory: () => ctrl,
          assetPath: 'assets/rive/dummy.riv',
        ),
      ),
    ));

    state.value = Running(
      startedAt: DateTime(2026, 5, 5),
      durationSec: 60,
      elapsedMs: 30000,
      finishFired: false,
      isPaused: false,
    );
    await tester.pump();
    expect(ctrl.progress.last, closeTo(0.5, 1e-9));
    expect(ctrl.overtime.last, 0.0);
    expect(ctrl.paused.last, isFalse);

    state.value = (state.value as Running).copyWith(isPaused: true);
    await tester.pump();
    expect(ctrl.paused.last, isTrue);

    await effects.close();
  });

  testWidgets('FinishReached side-effect fires the finish trigger exactly once', (tester) async {
    final ctrl = _FakeController();
    final effects = StreamController<TimerSideEffect>.broadcast();

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RiveTimerView(
        state: const Idle(60),
        sideEffects: effects.stream,
        controllerFactory: () => ctrl,
        assetPath: 'assets/rive/dummy.riv',
      ),
    ));
    effects.add(const FinishReached());
    await tester.pump();
    expect(ctrl.finishes, 1);
    await effects.close();
  });

  testWidgets('Idle state fires reset trigger', (tester) async {
    final ctrl = _FakeController();
    final effects = StreamController<TimerSideEffect>.broadcast();
    final state = ValueNotifier<TimerState>(Running(
      startedAt: DateTime(2026, 5, 5),
      durationSec: 60,
      elapsedMs: 0,
      finishFired: false,
      isPaused: false,
    ));

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<TimerState>(
        valueListenable: state,
        builder: (_, currentState, _) => RiveTimerView(
          state: currentState,
          sideEffects: effects.stream,
          controllerFactory: () => ctrl,
          assetPath: 'assets/rive/dummy.riv',
        ),
      ),
    ));
    state.value = const Idle(60);
    await tester.pump();
    expect(ctrl.resets, greaterThanOrEqualTo(1));
    await effects.close();
  });

  testWidgets('probeForTest with missing member shows SnackBar + Details action',
      (tester) async {
    final probe = _FakeProbeWithMissing(['finish']);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiveTimerView(
            state: const Idle(60),
            sideEffects: const Stream.empty(),
            assetPath: 'assets/rive/sand.riv',
            probeForTest: probe,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Check for SnackBar naming the missing member
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SnackBar &&
            (w.content as Text?)?.data?.contains('finish') == true &&
            (w.content as Text?)?.data?.contains('sand.riv') == true,
      ),
      findsOneWidget,
    );

    // Check for Details action
    expect(find.widgetWithText(SnackBarAction, 'Details'), findsOneWidget);
  });

  testWidgets('tapping Details action navigates to RiveFailureDetailScreen', (tester) async {
    final probe = _FakeProbeWithMissing(['finish']);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiveTimerView(
            state: const Idle(60),
            sideEffects: const Stream.empty(),
            assetPath: 'assets/rive/sand.riv',
            probeForTest: probe,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap the Details action
    await tester.tap(find.widgetWithText(SnackBarAction, 'Details'));
    await tester.pumpAndSettle();

    // Detail screen should be on the navigation stack
    expect(find.byType(RiveFailureDetailScreen), findsOneWidget);
  });

  testWidgets('probeForTest with all members present shows no SnackBar', (tester) async {
    final probe = _FakeProbe.allPresent();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiveTimerView(
            state: const Idle(60),
            sideEffects: const Stream.empty(),
            assetPath: 'assets/rive/sand.riv',
            probeForTest: probe,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // No SnackBar should be shown
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('existing controllerFactory tests continue to work (no regression)',
      (tester) async {
    final ctrl = _FakeController();
    final effects = StreamController<TimerSideEffect>.broadcast();

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RiveTimerView(
        state: const Idle(60),
        sideEffects: effects.stream,
        controllerFactory: () => ctrl,
        assetPath: 'assets/rive/dummy.riv',
      ),
    ));

    expect(ctrl.resets, 1);
    await effects.close();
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

  final bool hasProgressNumber;
  final bool hasOvertimeNumber;
  final bool hasPausedBoolean;
  final bool hasFinishTrigger;
  final bool hasResetTrigger;

  @override
  bool hasNumber(String name) {
    if (name == 'progress') return hasProgressNumber;
    if (name == 'overtime') return hasOvertimeNumber;
    return false;
  }

  @override
  bool hasBoolean(String name) {
    if (name == 'paused') return hasPausedBoolean;
    return false;
  }

  @override
  bool hasTrigger(String name) {
    if (name == 'finish') return hasFinishTrigger;
    if (name == 'reset') return hasResetTrigger;
    return false;
  }
}

class _FakeProbeWithMissing extends _FakeProbe {
  _FakeProbeWithMissing(List<String> missing)
      : super(
          hasProgressNumber: !missing.contains('progress'),
          hasOvertimeNumber: !missing.contains('overtime'),
          hasPausedBoolean: !missing.contains('paused'),
          hasFinishTrigger: !missing.contains('finish'),
          hasResetTrigger: !missing.contains('reset'),
        );
}
