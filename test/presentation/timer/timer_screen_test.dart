import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:visual_timer/core/wall_clock.dart';
import 'package:visual_timer/domain/entities/timer_spec.dart';
import 'package:visual_timer/domain/repositories/settings_repository.dart';
import 'package:visual_timer/domain/services/audio_service.dart';
import 'package:visual_timer/domain/timer/timer_engine.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';
import 'package:visual_timer/presentation/timer/timer_screen.dart';

class _FixedClock implements WallClock {
  _FixedClock(this.value);
  DateTime value;
  @override
  DateTime now() => value;
}

class _StubSettings implements SettingsRepository {
  _StubSettings({this.duration = 60, this.sound = true});
  int duration;
  bool sound;
  @override
  int get lastDurationSec => duration;
  @override
  Future<void> setLastDurationSec(int value) async => duration = value;
  @override
  bool get soundEnabled => sound;
  @override
  Future<void> setSoundEnabled(bool value) async => sound = value;
}

class _MockAudio extends Mock implements AudioService {}

class _NoOpController implements RiveTimerController {
  @override
  void setProgress(double value) {}
  @override
  void setOvertime(double value) {}
  @override
  void setPaused(bool value) {}
  @override
  void fireFinish() {}
  @override
  void fireReset() {}
}

class _Harness {
  _Harness(this.clock, this.ticks, this.audio, this.settings);
  final _FixedClock clock;
  final StreamController<DateTime> ticks;
  final _MockAudio audio;
  final _StubSettings settings;
}

const _spec = TimerSpec(id: 'x', name: 'X', rivAssetPath: 'assets/rive/x.riv');
final _start = DateTime(2026, 5, 5, 12);

Future<_Harness> _pumpScreen(
  WidgetTester tester, {
  int duration = 60,
  bool sound = true,
}) async {
  final clock = _FixedClock(_start);
  final ticks = StreamController<DateTime>.broadcast();
  addTearDown(() async {
    if (!ticks.isClosed) await ticks.close();
  });
  final audio = _MockAudio();
  when(() => audio.playFinishSound()).thenAnswer((_) async {});
  final settings = _StubSettings(duration: duration, sound: sound);
  await tester.pumpWidget(MaterialApp(
    home: TimerScreen(
      spec: _spec,
      clock: clock,
      ticker: () => ticks.stream,
      engine: const DefaultTimerEngine(),
      settings: settings,
      audio: audio,
      controllerFactory: _NoOpController.new,
    ),
  ));
  return _Harness(clock, ticks, audio, settings);
}

void main() {
  testWidgets('Start button transitions chips to disabled and shows time', (tester) async {
    await _pumpScreen(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
  });

  testWidgets('FinishReached plays sound when soundEnabled=true', (tester) async {
    final harness = await _pumpScreen(tester, duration: 1, sound: true);
    await tester.tap(find.text('Start'));
    await tester.pump();
    harness.ticks.add(_start.add(const Duration(seconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
    verify(() => harness.audio.playFinishSound()).called(1);
  });

  testWidgets('DurationChips disappear once Running', (tester) async {
    await _pumpScreen(tester);
    expect(find.text('1m'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('1m'), findsNothing);
  });

  testWidgets('Pause freezes the readout; Resume continues', (tester) async {
    final harness = await _pumpScreen(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    harness.ticks.add(_start.add(const Duration(seconds: 10)));
    await tester.pump();
    expect(find.text('00:50'), findsOneWidget);

    // Advance the clock before tapping so the bloc receives the correct
    // pause/resume timestamp — Pause/Resume buttons read clock.now() at tap.
    harness.clock.value = _start.add(const Duration(seconds: 10));
    await tester.tap(find.text('Pause'));
    await tester.pump();
    harness.ticks.add(_start.add(const Duration(seconds: 30)));
    await tester.pump();
    expect(find.text('00:50'), findsOneWidget);

    harness.clock.value = _start.add(const Duration(seconds: 30));
    await tester.tap(find.text('Resume'));
    await tester.pump();
    harness.ticks.add(_start.add(const Duration(seconds: 35)));
    await tester.pump();
    expect(find.text('00:45'), findsOneWidget);
  });

  testWidgets('Reset returns to Idle and chips reappear', (tester) async {
    await _pumpScreen(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('1m'), findsNothing);
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('1m'), findsOneWidget);
  });

  testWidgets('App resume dispatches AppResumed and recomputes elapsed', (tester) async {
    final harness = await _pumpScreen(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    // Simulate background: clock jumps forward, no ticks delivered.
    harness.clock.value = _start.add(const Duration(seconds: 25));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('00:35'), findsOneWidget);
  });

  testWidgets('FinishReached does NOT play sound when soundEnabled=false', (tester) async {
    final harness = await _pumpScreen(tester, sound: false);
    await tester.tap(find.text('Start'));
    await tester.pump();
    harness.ticks.add(_start.add(const Duration(seconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
    verifyNever(() => harness.audio.playFinishSound());
  });
}
