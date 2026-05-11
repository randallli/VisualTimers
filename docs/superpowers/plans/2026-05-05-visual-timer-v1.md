# VisualTimer v1 Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the v1 VisualTimer Flutter app — a gallery of Rive-driven visual timers with one shared state-machine contract, per the spec at `docs/superpowers/specs/2026-05-04-visual-timer-design.md`.

**Architecture:** Clean Architecture in three layers — `domain` (pure Dart, `TimerEngine` + sealed event/state/side-effect types + repository interfaces), `data` (concrete repos over `shared_preferences`/`audioplayers`/bundled assets), `presentation` (Flutter + flutter_bloc adapter, Rive view, gallery rotation cubit, settings). A small `core/` ring holds `WallClock` and Rive contract constants. Dependencies point inward; the engine is framework-free and multi-instance safe.

**Tech Stack:** Flutter 3.38, Dart 3 (sealed classes), `flutter_bloc`, `rive`, `shared_preferences`, `audioplayers`, `visibility_detector`, `bloc_test`, `mocktail`.

**Spec reference:** `docs/superpowers/specs/2026-05-04-visual-timer-design.md` — read it before starting; this plan implements it.

**Discipline:** TDD throughout (red → green → commit). One small change per commit. After each step that runs commands, verify the output matches "Expected" before moving on. Reference superpowers:test-driven-development if uncertain.

---

## Chunk 1: Scaffold & Core Ring

### Task 1: Flutter project scaffold

**Files:**
- Create: `pubspec.yaml` (via `flutter create`)
- Create: `analysis_options.yaml`
- Create: `.gitignore` (via `flutter create`)
- Create: `lib/main.dart` (placeholder, replaced later)

- [ ] **Step 1: Scaffold Flutter app**

Run from repo root:
```bash
flutter create --org com.visualtimer --project-name visual_timer --platforms=ios,android --empty .
```

This populates `lib/`, `test/`, `ios/`, `android/`, `pubspec.yaml`, `analysis_options.yaml`. The `--empty` flag skips the counter demo.

Expected: `pubspec.yaml`, `lib/main.dart`, `test/widget_test.dart` exist. Existing `CLAUDE.md`, `README.md`, `docs/` are preserved (Flutter create doesn't overwrite top-level files it didn't create).

- [ ] **Step 2: Add runtime dependencies**

Run:
```bash
flutter pub add flutter_bloc rive shared_preferences audioplayers visibility_detector
```

- [ ] **Step 3: Add dev dependencies**

Run:
```bash
flutter pub add --dev bloc_test mocktail
```

- [ ] **Step 4: Strengthen lints**

Replace `analysis_options.yaml` contents with:
```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    invalid_annotation_target: ignore

linter:
  rules:
    - prefer_relative_imports
    - require_trailing_commas
    - unawaited_futures
```

- [ ] **Step 5: Replace lib/main.dart with stub**

```dart
import 'package:flutter/material.dart';

void main() => runApp(const _Stub());

class _Stub extends StatelessWidget {
  const _Stub();
  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(body: Center(child: Text('VisualTimer'))),
  );
}
```

Delete the auto-generated `test/widget_test.dart` — it references the removed counter demo.

- [ ] **Step 6: Verify analyzer clean**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "Scaffold Flutter project and add dependencies"
```

---

### Task 2: CI — GitHub Actions analyze + test

**Files:**
- Create: `.github/workflows/flutter_ci.yml`
- Create: `.github/workflows/reusable-test.yml`

Modeled on `randallli/sirtet`'s workflows, simplified for VisualTimer (no web deploy, no integration-test job — placeholder `.riv` assets in Task 19 mean integration tests run against no-op controllers and don't need browser CI yet).

- [ ] **Step 1: Add reusable test workflow**

Create `.github/workflows/reusable-test.yml`:
```yaml
name: Reusable Test

on:
  workflow_call:
    inputs:
      coverage:
        type: boolean
        default: false

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.38.5'
          channel: 'stable'
          cache: true
      - run: flutter pub get
      - run: flutter test --concurrency=4 ${{ inputs.coverage && '--coverage' || '' }}
      - if: inputs.coverage
        uses: codecov/codecov-action@v3
        with:
          files: coverage/lcov.info
          flags: flutter
          name: flutter-coverage
```

- [ ] **Step 2: Add primary CI workflow**

Create `.github/workflows/flutter_ci.yml`:
```yaml
name: Flutter CI

on:
  push:
    branches: [main]
    paths:
      - 'lib/**'
      - 'test/**'
      - 'integration_test/**'
      - 'pubspec.yaml'
      - 'analysis_options.yaml'
      - '.github/workflows/**'
  pull_request:
    branches: [main]
    paths:
      - 'lib/**'
      - 'test/**'
      - 'integration_test/**'
      - 'pubspec.yaml'
      - 'analysis_options.yaml'
      - '.github/workflows/**'

jobs:
  analyze:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.38.5'
          channel: 'stable'
          cache: true
      - run: flutter pub get
      - run: flutter analyze --no-fatal-infos

  test:
    uses: ./.github/workflows/reusable-test.yml
    with:
      coverage: ${{ github.event_name == 'push' && github.ref == 'refs/heads/main' }}
```

- [ ] **Step 3: Commit**

```bash
git add .github/workflows
git commit -m "Add CI: flutter analyze + test on push/PR to main"
```

Expected: On the next push/PR, both `analyze` and `test` jobs run and pass against the Task 1 scaffold (the auto-generated test was deleted, so `flutter test` exits cleanly with no tests found).

---

### Task 3: Core — WallClock seam

**Files:**
- Create: `lib/core/wall_clock.dart`
- Create: `lib/data/system_wall_clock.dart`
- Create: `test/data/system_wall_clock_test.dart`

- [ ] **Step 1: Write failing test**

`test/data/system_wall_clock_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/data/system_wall_clock.dart';

void main() {
  test('SystemWallClock.now returns a recent DateTime', () {
    final before = DateTime.now();
    final clock = SystemWallClock();
    final reading = clock.now();
    final after = DateTime.now();
    expect(reading.isBefore(before), isFalse);
    expect(reading.isAfter(after), isFalse);
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/data/system_wall_clock_test.dart`
Expected: FAIL — `wall_clock.dart`/`system_wall_clock.dart` don't exist.

- [ ] **Step 3: Implement WallClock interface**

`lib/core/wall_clock.dart`:
```dart
abstract interface class WallClock {
  DateTime now();
}
```

- [ ] **Step 4: Implement SystemWallClock**

`lib/data/system_wall_clock.dart`:
```dart
import '../core/wall_clock.dart';

class SystemWallClock implements WallClock {
  const SystemWallClock();
  @override
  DateTime now() => DateTime.now();
}
```

- [ ] **Step 5: Run — expect pass**

Run: `flutter test test/data/system_wall_clock_test.dart`
Expected: All tests passed.

- [ ] **Step 6: Commit**

```bash
git add lib/core test/data lib/data
git commit -m "Add WallClock seam with SystemWallClock impl"
```

---

### Task 4: Core — Rive contract constants

**Files:**
- Create: `lib/core/rive_contract.dart`

> **Note:** v1 uses Rive Data Binding (View Models). The constants below are property paths on the default ViewModel, despite the legacy `kInput*`/`kTrigger*` naming retained for diff continuity. The decision to lock Data Binding for v1 (closing [#15](https://github.com/tripleli/VisualTimers/issues/15)) was made between Chunk 3 and Chunk 4 — see `docs/superpowers/plans/2026-05-06-rive-timer-view.md`. The doc comment shown below is refreshed in Task 13's plan.

- [ ] **Step 1: Write the file**

`lib/core/rive_contract.dart`:
```dart
/// String keys for the shared Rive state-machine contract.
/// All timer .riv assets must expose a state machine matching these names.
/// See docs/superpowers/specs/2026-05-04-visual-timer-design.md §"Rive state-machine contract".
///
/// (This original doc comment is rewritten in Task 13 to reflect the locked
/// Data Binding contract; see docs/superpowers/plans/2026-05-06-rive-timer-view.md
/// Step 1a.)
const kStateMachineName = 'OverTimer';
const kInputProgress = 'progress';
const kInputOvertime = 'overtime';
const kInputPaused = 'paused';
const kTriggerFinish = 'finish';
const kTriggerReset = 'reset';
```

No tests — pure constants.

- [ ] **Step 2: Verify analyzer**

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/core/rive_contract.dart
git commit -m "Add Rive contract constants"
```

---

## Chunk 2: Domain Layer

### Task 5: Domain — TimerSpec & preset durations

**Files:**
- Create: `lib/domain/entities/timer_spec.dart`
- Create: `lib/domain/timer/preset_durations.dart`
- Create: `test/domain/entities/timer_spec_test.dart`

- [ ] **Step 1: Write failing test**

`test/domain/entities/timer_spec_test.dart`:
```dart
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
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/domain/entities/timer_spec_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement TimerSpec**

`lib/domain/entities/timer_spec.dart`:
```dart
class TimerSpec {
  const TimerSpec({
    required this.id,
    required this.name,
    required this.rivAssetPath,
    this.artboard,
  });

  final String id;
  final String name;
  final String rivAssetPath;
  final String? artboard;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimerSpec &&
          other.id == id &&
          other.name == name &&
          other.rivAssetPath == rivAssetPath &&
          other.artboard == artboard;

  @override
  int get hashCode => Object.hash(id, name, rivAssetPath, artboard);
}
```

- [ ] **Step 4: Add preset durations**

`lib/domain/timer/preset_durations.dart`:
```dart
/// Preset durations in seconds — 1m, 3m, 5m, 10m, 15m, 30m.
const kPresetDurationsSec = <int>[60, 180, 300, 600, 900, 1800];
const kDefaultDurationSec = 300;
```

- [ ] **Step 5: Run tests**

Run: `flutter test`
Expected: All passed.

- [ ] **Step 6: Commit**

```bash
git add lib/domain test/domain
git commit -m "Add TimerSpec entity and preset durations"
```

---

### Task 6: Domain — Sealed event/state/side-effect/step types

**Files:**
- Create: `lib/domain/timer/timer_event.dart`
- Create: `lib/domain/timer/timer_state.dart`
- Create: `lib/domain/timer/timer_side_effect.dart`
- Create: `lib/domain/timer/timer_step.dart`
- Create: `test/domain/timer/timer_state_test.dart`

These have no behavior tests on their own (they're plain data); the test below verifies the derived getters on `Running`. The engine tests in Task 7 will exercise them in earnest.

- [ ] **Step 1: Write failing test for Running getters**

`test/domain/timer/timer_state_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';

void main() {
  group('Running derived getters', () {
    final start = DateTime(2026, 5, 5, 12);
    Running r({int dur = 60, int elapsed = 0, bool paused = false, int? pausedAt}) =>
        Running(
          startedAt: start,
          durationSec: dur,
          elapsedMs: elapsed,
          finishFired: false,
          isPaused: paused,
          pausedElapsedMs: pausedAt,
        );

    test('progress clamps to [0,1]', () {
      expect(r(elapsed: 0).progress, 0.0);
      expect(r(elapsed: 30000).progress, closeTo(0.5, 1e-9));
      expect(r(elapsed: 60000).progress, 1.0);
      expect(r(elapsed: 120000).progress, 1.0);
    });

    test('remainingMs goes negative in overrun', () {
      expect(r(elapsed: 60000).remainingMs, 0);
      expect(r(elapsed: 75000).remainingMs, -15000);
    });

    test('overtimeSec is zero pre-finish, positive in overrun', () {
      expect(r(elapsed: 30000).overtimeSec, 0);
      expect(r(elapsed: 75000).overtimeSec, 15);
    });
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/domain/timer/timer_state_test.dart`
Expected: FAIL — files don't exist.

- [ ] **Step 3: Implement TimerEvent**

`lib/domain/timer/timer_event.dart`:
```dart
sealed class TimerEvent {
  const TimerEvent();
}

class Started extends TimerEvent {
  const Started({required this.durationSec, required this.startedAt});
  final int durationSec;
  final DateTime startedAt;
}

class Paused extends TimerEvent {
  const Paused(this.at);
  final DateTime at;
}

class Resumed extends TimerEvent {
  const Resumed(this.at);
  final DateTime at;
}

class ResetRequested extends TimerEvent {
  const ResetRequested();
}

class Ticked extends TimerEvent {
  const Ticked(this.now);
  final DateTime now;
}

class AppResumed extends TimerEvent {
  const AppResumed(this.now);
  final DateTime now;
}

class DurationSelected extends TimerEvent {
  const DurationSelected(this.durationSec);
  final int durationSec;
}
```

Note: `ResetRequested` rather than `Reset` to avoid confusion with the verb in the side-effect stream.

- [ ] **Step 4: Implement TimerState**

`lib/domain/timer/timer_state.dart`:
```dart
sealed class TimerState {
  const TimerState();
}

class Idle extends TimerState {
  const Idle(this.durationSec);
  final int durationSec;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Idle && other.durationSec == durationSec;
  @override
  int get hashCode => durationSec.hashCode;
}

class Running extends TimerState {
  const Running({
    required this.startedAt,
    required this.durationSec,
    required this.elapsedMs,
    required this.finishFired,
    required this.isPaused,
    this.pausedElapsedMs,
  });

  final DateTime startedAt;
  final int durationSec;
  final int elapsedMs;
  final bool finishFired;
  final bool isPaused;
  final int? pausedElapsedMs;

  int get remainingMs => durationSec * 1000 - elapsedMs;
  int get overtimeSec => remainingMs >= 0 ? 0 : (-remainingMs) ~/ 1000;
  double get progress {
    final p = elapsedMs / (durationSec * 1000);
    if (p < 0) return 0.0;
    if (p > 1) return 1.0;
    return p;
  }

  Running copyWith({
    int? elapsedMs,
    bool? finishFired,
    bool? isPaused,
    int? pausedElapsedMs,
    bool clearPausedElapsed = false,
  }) =>
      Running(
        startedAt: startedAt,
        durationSec: durationSec,
        elapsedMs: elapsedMs ?? this.elapsedMs,
        finishFired: finishFired ?? this.finishFired,
        isPaused: isPaused ?? this.isPaused,
        pausedElapsedMs: clearPausedElapsed ? null : (pausedElapsedMs ?? this.pausedElapsedMs),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Running &&
          other.startedAt == startedAt &&
          other.durationSec == durationSec &&
          other.elapsedMs == elapsedMs &&
          other.finishFired == finishFired &&
          other.isPaused == isPaused &&
          other.pausedElapsedMs == pausedElapsedMs;
  @override
  int get hashCode =>
      Object.hash(startedAt, durationSec, elapsedMs, finishFired, isPaused, pausedElapsedMs);
}
```

- [ ] **Step 5: Implement side-effect and step**

`lib/domain/timer/timer_side_effect.dart`:
```dart
sealed class TimerSideEffect {
  const TimerSideEffect();
}

class FinishReached extends TimerSideEffect {
  const FinishReached();
}
```

`lib/domain/timer/timer_step.dart`:
```dart
import 'timer_side_effect.dart';
import 'timer_state.dart';

class TimerStep {
  const TimerStep(this.next, [this.sideEffects = const []]);
  final TimerState next;
  final List<TimerSideEffect> sideEffects;
}
```

- [ ] **Step 6: Run tests**

Run: `flutter test test/domain/timer/timer_state_test.dart`
Expected: All passed.

- [ ] **Step 7: Commit**

```bash
git add lib/domain/timer test/domain/timer
git commit -m "Add sealed TimerEvent, TimerState, TimerSideEffect, TimerStep"
```

---

### Task 7: Domain — TimerEngine

The engine is the heart of the spec. It is pure: same `(state, event)` pair always yields the same `TimerStep`. No `DateTime.now()` reads. All transitions in §"Rive state-machine contract" of the spec are tested here.

**Files:**
- Create: `lib/domain/timer/timer_engine.dart`
- Create: `test/domain/timer/timer_engine_test.dart`

- [ ] **Step 1: Write failing tests — Idle handling**

`test/domain/timer/timer_engine_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_engine.dart';
import 'package:visual_timer/domain/timer/timer_event.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';

void main() {
  final engine = const DefaultTimerEngine();
  final t0 = DateTime(2026, 5, 5, 12);

  group('Idle', () {
    test('DurationSelected updates Idle.durationSec', () {
      final step = engine.next(const Idle(60), const DurationSelected(120));
      expect(step.next, const Idle(120));
      expect(step.sideEffects, isEmpty);
    });

    test('Started transitions Idle → Running with elapsed 0', () {
      final step = engine.next(const Idle(60), Started(durationSec: 60, startedAt: t0));
      expect(step.next, isA<Running>());
      final r = step.next as Running;
      expect(r.startedAt, t0);
      expect(r.durationSec, 60);
      expect(r.elapsedMs, 0);
      expect(r.finishFired, isFalse);
      expect(r.isPaused, isFalse);
    });

    test('Ticked in Idle is a no-op', () {
      final state = const Idle(60);
      expect(engine.next(state, Ticked(t0)).next, same(state));
    });

    test('AppResumed in Idle is a no-op', () {
      final state = const Idle(60);
      expect(engine.next(state, AppResumed(t0)).next, same(state));
    });

    test('DurationSelected mid-Running is ignored', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 5000,
        finishFired: false,
        isPaused: false,
      );
      expect(engine.next(r, const DurationSelected(120)).next, r);
    });
  });

  group('Running — Ticked', () {
    Running running({int elapsed = 0, bool finishFired = false, int dur = 60}) =>
        Running(
          startedAt: t0,
          durationSec: dur,
          elapsedMs: elapsed,
          finishFired: finishFired,
          isPaused: false,
        );

    test('updates elapsedMs from wall clock', () {
      final step = engine.next(running(), Ticked(t0.add(const Duration(seconds: 5))));
      expect((step.next as Running).elapsedMs, 5000);
      expect(step.sideEffects, isEmpty);
    });

    test('zero crossing emits exactly one FinishReached', () {
      final step = engine.next(running(), Ticked(t0.add(const Duration(seconds: 60))));
      final r = step.next as Running;
      expect(r.elapsedMs, 60000);
      expect(r.finishFired, isTrue);
      expect(step.sideEffects, [isA<FinishReached>()]);
    });

    test('subsequent ticks past zero do not re-emit FinishReached', () {
      final afterFinish = running(elapsed: 60000, finishFired: true);
      final step = engine.next(afterFinish, Ticked(t0.add(const Duration(seconds: 75))));
      final r = step.next as Running;
      expect(r.elapsedMs, 75000);
      expect(r.finishFired, isTrue);
      expect(step.sideEffects, isEmpty);
    });

    test('Ticked is ignored while paused (elapsedMs unchanged)', () {
      final paused = running().copyWith(isPaused: true, pausedElapsedMs: 10000);
      final step = engine.next(paused, Ticked(t0.add(const Duration(seconds: 30))));
      expect((step.next as Running).elapsedMs, paused.elapsedMs);
    });
  });

  group('Running — Pause / Resume', () {
    test('Paused freezes elapsedMs and records pausedElapsedMs', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, Paused(t0.add(const Duration(seconds: 10))));
      final next = step.next as Running;
      expect(next.isPaused, isTrue);
      expect(next.elapsedMs, 10000);
      expect(next.pausedElapsedMs, 10000);
    });

    test('Resumed shifts startedAt so wall-clock math continues from the pause point', () {
      final paused = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: true,
        pausedElapsedMs: 10000,
      );
      // Pretend 5 wall-seconds elapsed while paused; resume at t0 + 15s.
      final resumeAt = t0.add(const Duration(seconds: 15));
      final step = engine.next(paused, Resumed(resumeAt));
      final r = step.next as Running;
      expect(r.isPaused, isFalse);
      expect(r.pausedElapsedMs, isNull);
      // After Resume, a tick at resumeAt should report elapsedMs == 10000 (no progress during pause).
      final tick = engine.next(r, Ticked(resumeAt));
      expect((tick.next as Running).elapsedMs, 10000);
    });
  });

  group('Reset', () {
    test('ResetRequested from Running returns Idle preserving durationSec', () {
      final r = Running(
        startedAt: t0,
        durationSec: 180,
        elapsedMs: 50000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, const ResetRequested());
      expect(step.next, const Idle(180));
    });

    test('ResetRequested from Idle is a no-op', () {
      final step = engine.next(const Idle(60), const ResetRequested());
      expect(step.next, const Idle(60));
    });
  });

  group('AppResumed', () {
    test('recomputes elapsed from wall clock', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 5000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, AppResumed(t0.add(const Duration(seconds: 30))));
      expect((step.next as Running).elapsedMs, 30000);
      expect(step.sideEffects, isEmpty);
    });

    test('zero-crossing during background fires FinishReached on resume', () {
      final r = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 30000,
        finishFired: false,
        isPaused: false,
      );
      final step = engine.next(r, AppResumed(t0.add(const Duration(seconds: 90))));
      final next = step.next as Running;
      expect(next.elapsedMs, 90000);
      expect(next.finishFired, isTrue);
      expect(step.sideEffects, [isA<FinishReached>()]);
    });

    test('AppResumed when paused does not advance elapsed', () {
      final paused = Running(
        startedAt: t0,
        durationSec: 60,
        elapsedMs: 10000,
        finishFired: false,
        isPaused: true,
        pausedElapsedMs: 10000,
      );
      final step = engine.next(paused, AppResumed(t0.add(const Duration(hours: 1))));
      expect((step.next as Running).elapsedMs, 10000);
    });
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/domain/timer/timer_engine_test.dart`
Expected: FAIL — engine doesn't exist.

- [ ] **Step 3: Implement DefaultTimerEngine**

`lib/domain/timer/timer_engine.dart`:
```dart
import 'timer_event.dart';
import 'timer_side_effect.dart';
import 'timer_state.dart';
import 'timer_step.dart';

abstract interface class TimerEngine {
  TimerStep next(TimerState current, TimerEvent event);
}

class DefaultTimerEngine implements TimerEngine {
  const DefaultTimerEngine();

  @override
  TimerStep next(TimerState current, TimerEvent event) {
    return switch (current) {
      Idle() => _idle(current, event),
      Running() => _running(current, event),
    };
  }

  // Explicit branches (no `_` catch-all) so that adding a new TimerEvent
  // variant breaks the build at every switch — preserves the OCP-style
  // closed-vocabulary guarantee called out in the spec's BLoC/SOLID notes.
  TimerStep _idle(Idle s, TimerEvent event) => switch (event) {
        DurationSelected(:final durationSec) => TimerStep(Idle(durationSec)),
        Started(:final durationSec, :final startedAt) => TimerStep(Running(
            startedAt: startedAt,
            durationSec: durationSec,
            elapsedMs: 0,
            finishFired: false,
            isPaused: false,
          )),
        Ticked() => TimerStep(s),
        AppResumed() => TimerStep(s),
        Paused() => TimerStep(s),
        Resumed() => TimerStep(s),
        ResetRequested() => TimerStep(s),
      };

  TimerStep _running(Running s, TimerEvent event) => switch (event) {
        Ticked(:final now) => _advance(s, now, fromAppResume: false),
        AppResumed(:final now) => _advance(s, now, fromAppResume: true),
        Paused(:final at) => () {
            final e = _elapsedAt(s, at);
            return TimerStep(s.copyWith(isPaused: true, pausedElapsedMs: e, elapsedMs: e));
          }(),
        Resumed(:final at) => _resume(s, at),
        ResetRequested() => TimerStep(Idle(s.durationSec)),
        DurationSelected() => TimerStep(s), // ignored mid-run
        Started() => TimerStep(s), // ignored mid-run
      };

  /// Compute elapsed at `now` for a non-paused Running.
  int _elapsedAt(Running s, DateTime now) {
    if (s.isPaused) return s.pausedElapsedMs ?? s.elapsedMs;
    return now.difference(s.startedAt).inMilliseconds;
  }

  TimerStep _advance(Running s, DateTime now, {required bool fromAppResume}) {
    if (s.isPaused) return TimerStep(s);
    final elapsed = _elapsedAt(s, now);
    final crossedZero = !s.finishFired && elapsed >= s.durationSec * 1000;
    final next = s.copyWith(
      elapsedMs: elapsed,
      finishFired: s.finishFired || crossedZero,
    );
    return TimerStep(next, crossedZero ? const [FinishReached()] : const []);
  }

  TimerStep _resume(Running s, DateTime resumedAt) {
    if (!s.isPaused) return TimerStep(s);
    // Shift startedAt forward by the pause duration so elapsed math continues from pausedElapsedMs.
    final pausedElapsed = s.pausedElapsedMs ?? s.elapsedMs;
    final newStartedAt = resumedAt.subtract(Duration(milliseconds: pausedElapsed));
    return TimerStep(Running(
      startedAt: newStartedAt,
      durationSec: s.durationSec,
      elapsedMs: pausedElapsed,
      finishFired: s.finishFired,
      isPaused: false,
    ));
  }
}
```

- [ ] **Step 4: Run — expect pass**

Run: `flutter test test/domain/timer/timer_engine_test.dart`
Expected: All passed.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/timer/timer_engine.dart test/domain/timer/timer_engine_test.dart
git commit -m "Implement DefaultTimerEngine with full transition coverage"
```

---

### Task 8: Domain — Repository and service interfaces

**Files:**
- Create: `lib/domain/repositories/settings_repository.dart`
- Create: `lib/domain/repositories/timer_catalog_repository.dart`
- Create: `lib/domain/services/audio_service.dart`

These are pure interfaces — no tests on the abstracts; concretes are tested in Chunk 3.

- [ ] **Step 1: Write SettingsRepository**

`lib/domain/repositories/settings_repository.dart`:
```dart
abstract interface class SettingsRepository {
  int get lastDurationSec;
  Future<void> setLastDurationSec(int value);
  bool get soundEnabled;
  Future<void> setSoundEnabled(bool value);
}
```

- [ ] **Step 2: Write TimerCatalogRepository**

`lib/domain/repositories/timer_catalog_repository.dart`:
```dart
import '../entities/timer_spec.dart';

abstract interface class TimerCatalogRepository {
  List<TimerSpec> all();
}
```

- [ ] **Step 3: Write AudioService**

`lib/domain/services/audio_service.dart`:
```dart
abstract interface class AudioService {
  Future<void> playFinishSound();
}
```

- [ ] **Step 4: Verify analyzer**

Run: `flutter analyze`
Expected: No issues.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/repositories lib/domain/services
git commit -m "Add SettingsRepository, TimerCatalogRepository, AudioService interfaces"
```

---

## Chunk 3: Data Layer

### Task 9: Data — SharedPrefsSettingsRepository

**Files:**
- Create: `lib/data/repositories/shared_prefs_settings_repository.dart`
- Create: `test/data/repositories/shared_prefs_settings_repository_test.dart`

- [ ] **Step 1: Write failing tests**

`test/data/repositories/shared_prefs_settings_repository_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visual_timer/data/repositories/shared_prefs_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPrefsSettingsRepository> build([Map<String, Object> initial = const {}]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
  }

  test('defaults: lastDurationSec=300, soundEnabled=true', () async {
    final repo = await build();
    expect(repo.lastDurationSec, 300);
    expect(repo.soundEnabled, isTrue);
  });

  test('setLastDurationSec persists and is readable', () async {
    final repo = await build();
    await repo.setLastDurationSec(600);
    expect(repo.lastDurationSec, 600);
  });

  test('setSoundEnabled persists and is readable', () async {
    final repo = await build();
    await repo.setSoundEnabled(false);
    expect(repo.soundEnabled, isFalse);
  });

  test('reads pre-existing values from storage', () async {
    final repo = await build({'lastDurationSec': 900, 'soundEnabled': false});
    expect(repo.lastDurationSec, 900);
    expect(repo.soundEnabled, isFalse);
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/data/repositories/shared_prefs_settings_repository_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`lib/data/repositories/shared_prefs_settings_repository.dart`:
```dart
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/settings_repository.dart';
import '../../domain/timer/preset_durations.dart';

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  static const _kLastDuration = 'lastDurationSec';
  static const _kSoundEnabled = 'soundEnabled';

  final SharedPreferences _prefs;

  @override
  int get lastDurationSec => _prefs.getInt(_kLastDuration) ?? kDefaultDurationSec;

  @override
  Future<void> setLastDurationSec(int value) => _prefs.setInt(_kLastDuration, value);

  @override
  bool get soundEnabled => _prefs.getBool(_kSoundEnabled) ?? true;

  @override
  Future<void> setSoundEnabled(bool value) => _prefs.setBool(_kSoundEnabled, value);
}
```

- [ ] **Step 4: Run — expect pass**

Run: `flutter test test/data/repositories/shared_prefs_settings_repository_test.dart`
Expected: All passed.

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories test/data/repositories
git commit -m "Add SharedPrefsSettingsRepository"
```

---

### Task 10: Data — BundledTimerCatalogRepository

**Files:**
- Create: `lib/data/repositories/bundled_timer_catalog_repository.dart`
- Create: `test/data/repositories/bundled_timer_catalog_repository_test.dart`

For now, the bundled list will be empty — Task 18 adds the actual `.riv` assets. We test the contract.

- [ ] **Step 1: Write failing test**

`test/data/repositories/bundled_timer_catalog_repository_test.dart`:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/data/repositories/bundled_timer_catalog_repository.dart';

void main() {
  test('returns a non-null list (may be empty in early scaffolding)', () {
    final repo = const BundledTimerCatalogRepository();
    expect(repo.all(), isNotNull);
  });

  test('all ids are unique', () {
    final ids = const BundledTimerCatalogRepository().all().map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('all rivAssetPaths start with assets/rive/', () {
    for (final spec in const BundledTimerCatalogRepository().all()) {
      expect(spec.rivAssetPath, startsWith('assets/rive/'));
    }
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/data/repositories/bundled_timer_catalog_repository_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`lib/data/repositories/bundled_timer_catalog_repository.dart`:
```dart
import '../../domain/entities/timer_spec.dart';
import '../../domain/repositories/timer_catalog_repository.dart';

class BundledTimerCatalogRepository implements TimerCatalogRepository {
  const BundledTimerCatalogRepository();

  @override
  List<TimerSpec> all() => const <TimerSpec>[
        // Populated in Task 18 once .riv assets are bundled.
      ];
}
```

- [ ] **Step 4: Run — expect pass**

Run: `flutter test test/data/repositories/bundled_timer_catalog_repository_test.dart`
Expected: All passed.

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories test/data/repositories
git commit -m "Add BundledTimerCatalogRepository (empty list; populated with assets later)"
```

---

### Task 11: Data — AudioPlayersAudioService

**Files:**
- Create: `lib/data/services/audioplayers_audio_service.dart`
- Create: `test/data/services/audioplayers_audio_service_test.dart`

`audioplayers` exposes `AudioPlayer.play(Source)`. We inject the player factory so tests can supply a mock.

- [ ] **Step 1: Write failing test**

`test/data/services/audioplayers_audio_service_test.dart`:
```dart
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:visual_timer/data/services/audioplayers_audio_service.dart';

class _MockPlayer extends Mock implements AudioPlayer {}

class _FakeSource extends Fake implements Source {}

void main() {
  setUpAll(() => registerFallbackValue(_FakeSource()));

  test('playFinishSound delegates to AudioPlayer.play with AssetSource', () async {
    final player = _MockPlayer();
    when(() => player.play(any())).thenAnswer((_) async {});
    final svc = AudioPlayersAudioService(playerFactory: () => player);
    await svc.playFinishSound();
    final captured = verify(() => player.play(captureAny())).captured.single as AssetSource;
    expect(captured.path, 'audio/finish.mp3');
  });

  test('swallows errors from underlying player', () async {
    final player = _MockPlayer();
    when(() => player.play(any())).thenThrow(StateError('boom'));
    final svc = AudioPlayersAudioService(playerFactory: () => player);
    // Must not throw.
    await svc.playFinishSound();
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/data/services/audioplayers_audio_service_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`lib/data/services/audioplayers_audio_service.dart`:
```dart
import 'package:audioplayers/audioplayers.dart';

import '../../domain/services/audio_service.dart';

typedef AudioPlayerFactory = AudioPlayer Function();

class AudioPlayersAudioService implements AudioService {
  AudioPlayersAudioService({AudioPlayerFactory? playerFactory})
      : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayerFactory _playerFactory;

  @override
  Future<void> playFinishSound() async {
    try {
      final player = _playerFactory();
      await player.play(AssetSource('audio/finish.mp3'));
    } catch (_) {
      // Audio failures must never crash the app.
    }
  }
}
```

Note the asset path: `audioplayers`'s `AssetSource` is relative to `assets/`, so `'audio/finish.mp3'` resolves to `assets/audio/finish.mp3`.

- [ ] **Step 4: Run — expect pass**

Run: `flutter test test/data/services/audioplayers_audio_service_test.dart`
Expected: All passed.

- [ ] **Step 5: Commit**

```bash
git add lib/data/services test/data/services
git commit -m "Add AudioPlayersAudioService that swallows playback errors"
```

---

## Chunk 4: TimerBloc & Rive View

### Task 12: Presentation — TimerBloc

**Files:**
- Create: `lib/presentation/timer/timer_bloc.dart`
- Create: `test/presentation/timer/timer_bloc_test.dart`

The Bloc owns: ticker subscription, `WallClock` injection, side-effect controller. It does NOT contain business logic — it forwards to `TimerEngine`.

The ticker is injected as a `Stream<DateTime> Function()` so tests can supply a synthetic stream. Production wires a `Stream.periodic` with the WallClock.

- [ ] **Step 1: Write failing test — start/tick/finish**

`test/presentation/timer/timer_bloc_test.dart`:
```dart
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/core/wall_clock.dart';
import 'package:visual_timer/domain/timer/timer_engine.dart';
import 'package:visual_timer/domain/timer/timer_event.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';
import 'package:visual_timer/presentation/timer/timer_bloc.dart';

class _FakeClock implements WallClock {
  _FakeClock(this.value);
  DateTime value;
  @override
  DateTime now() => value;
}

void main() {
  final t0 = DateTime(2026, 5, 5, 12);

  group('TimerBloc', () {
    late _FakeClock clock;
    late StreamController<DateTime> ticks;

    setUp(() {
      clock = _FakeClock(t0);
      ticks = StreamController<DateTime>.broadcast();
    });

    tearDown(() => ticks.close());

    TimerBloc build({int initialDuration = 60}) => TimerBloc(
          engine: const DefaultTimerEngine(),
          clock: clock,
          ticker: () => ticks.stream,
          initialDurationSec: initialDuration,
        );

    blocTest<TimerBloc, TimerState>(
      'starts in Idle with provided duration',
      build: build,
      verify: (bloc) => expect(bloc.state, const Idle(60)),
    );

    blocTest<TimerBloc, TimerState>(
      'Started transitions to Running and ticks advance elapsed',
      build: build,
      act: (bloc) async {
        bloc.add(Started(durationSec: 60, startedAt: t0));
        await Future<void>.delayed(Duration.zero);
        ticks.add(t0.add(const Duration(seconds: 5)));
      },
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        final r = bloc.state as Running;
        expect(r.elapsedMs, 5000);
      },
    );

    test('FinishReached side-effect emitted exactly once on zero crossing', () async {
      final bloc = build();
      final received = <TimerSideEffect>[];
      final sub = bloc.sideEffects.listen(received.add);
      bloc.add(Started(durationSec: 60, startedAt: t0));
      await Future<void>.delayed(Duration.zero);
      ticks.add(t0.add(const Duration(seconds: 60)));
      ticks.add(t0.add(const Duration(seconds: 75)));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received.whereType<FinishReached>().length, 1);
      await sub.cancel();
      await bloc.close();
    });

    test('two TimerBloc instances run independently', () async {
      final bloc1 = build(initialDuration: 60);
      final ticks2 = StreamController<DateTime>.broadcast();
      final bloc2 = TimerBloc(
        engine: const DefaultTimerEngine(),
        clock: clock,
        ticker: () => ticks2.stream,
        initialDurationSec: 30,
      );
      bloc1.add(Started(durationSec: 60, startedAt: t0));
      bloc2.add(Started(durationSec: 30, startedAt: t0));
      await Future<void>.delayed(Duration.zero);
      ticks.add(t0.add(const Duration(seconds: 5)));
      ticks2.add(t0.add(const Duration(seconds: 10)));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect((bloc1.state as Running).elapsedMs, 5000);
      expect((bloc2.state as Running).elapsedMs, 10000);
      await bloc1.close();
      await bloc2.close();
      await ticks2.close();
    });
  });
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/presentation/timer/timer_bloc_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement TimerBloc**

`lib/presentation/timer/timer_bloc.dart`:
```dart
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
      for (final s in step.sideEffects) {
        _sideEffects.add(s);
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
  void _syncTickerForState(TimerState s) {
    final shouldRun = s is Running && !s.isPaused;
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
    return super.close();
  }
}
```

- [ ] **Step 4: Run — expect pass**

Run: `flutter test test/presentation/timer/timer_bloc_test.dart`
Expected: All passed.

- [ ] **Step 5: Commit**

```bash
git add lib/presentation/timer/timer_bloc.dart test/presentation/timer/timer_bloc_test.dart
git commit -m "Add TimerBloc adapter with side-effects stream and multi-instance independence test"
```

---

### Task 13: Presentation — RiveTimerController interface, default impl, RiveTimerView

> **⚠ SUPERSEDED — DO NOT EXECUTE THE STEPS BELOW.**
> The code in this task targets the legacy Rive API (`RiveAnimation.asset`, `StateMachineController.fromArtboard`, `findInput`, `SMINumber`/`SMIBool`/`SMITrigger`) which does not exist in `rive: 0.14.6` (the version resolved in `pubspec.lock`). The spec was also updated to lock Rive Data Binding (View Models) as the v1 contract.
>
> **Use [`docs/superpowers/plans/2026-05-06-rive-timer-view.md`](./2026-05-06-rive-timer-view.md) instead.** It is a self-contained replacement for this task and is the only Task 13 plan that should be executed.

**Files:**
- Create: `lib/presentation/timer/rive_timer_controller.dart`
- Create: `lib/presentation/timer/rive_timer_view.dart`
- Create: `test/presentation/timer/rive_timer_view_test.dart`

The `RiveTimerController` interface lets the widget test verify input/trigger calls without loading a real `.riv` file.

- [ ] **Step 1: Write the interface**

`lib/presentation/timer/rive_timer_controller.dart`:
```dart
abstract interface class RiveTimerController {
  void setProgress(double v);
  void setOvertime(double v);
  void setPaused(bool v);
  void fireFinish();
  void fireReset();
}
```

The `DefaultRiveTimerController` (real Rive integration) is implemented inside `RiveTimerView` using the `rive` package's `StateMachineController`. We'll add it after the test scaffolding.

- [ ] **Step 2: Write failing widget test with a fake controller**

`test/presentation/timer/rive_timer_view_test.dart`:
```dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/timer/timer_side_effect.dart';
import 'package:visual_timer/domain/timer/timer_state.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';
import 'package:visual_timer/presentation/timer/rive_timer_view.dart';

class _FakeController implements RiveTimerController {
  final List<double> progress = [];
  final List<double> overtime = [];
  final List<bool> paused = [];
  int finishes = 0;
  int resets = 0;

  @override
  void setProgress(double v) => progress.add(v);
  @override
  void setOvertime(double v) => overtime.add(v);
  @override
  void setPaused(bool v) => paused.add(v);
  @override
  void fireFinish() => finishes++;
  @override
  void fireReset() => resets++;
}

void main() {
  testWidgets('maps Running state to progress/overtime/paused inputs', (tester) async {
    final ctrl = _FakeController();
    final effects = StreamController<TimerSideEffect>.broadcast();
    final state = ValueNotifier<TimerState>(const Idle(60));

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ValueListenableBuilder<TimerState>(
        valueListenable: state,
        builder: (_, s, __) => RiveTimerView(
          state: s,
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
        builder: (_, s, __) => RiveTimerView(
          state: s,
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
}
```

- [ ] **Step 3: Run — expect failure**

Run: `flutter test test/presentation/timer/rive_timer_view_test.dart`
Expected: FAIL.

- [ ] **Step 4: Implement RiveTimerView**

`lib/presentation/timer/rive_timer_view.dart`:
```dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart' as rive;

import '../../core/rive_contract.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import 'rive_timer_controller.dart';

typedef RiveTimerControllerFactory = RiveTimerController Function();

/// Widget that drives a Rive state machine from TimerState + side-effects.
/// Owns no business logic — this is a thin adapter from domain types to Rive inputs.
class RiveTimerView extends StatefulWidget {
  const RiveTimerView({
    super.key,
    required this.state,
    required this.sideEffects,
    required this.assetPath,
    this.artboard,
    this.controllerFactory,
  });

  final TimerState state;
  final Stream<TimerSideEffect> sideEffects;
  final String assetPath;
  final String? artboard;

  /// Test-only seam. When null, builds a real Rive view.
  final RiveTimerControllerFactory? controllerFactory;

  @override
  State<RiveTimerView> createState() => _RiveTimerViewState();
}

class _RiveTimerViewState extends State<RiveTimerView> {
  RiveTimerController? _controller;
  StreamSubscription<TimerSideEffect>? _sub;
  bool _wasIdle = false;

  @override
  void initState() {
    super.initState();
    if (widget.controllerFactory != null) {
      _controller = widget.controllerFactory!();
    }
    _sub = widget.sideEffects.listen(_onSideEffect);
    _apply();
  }

  @override
  void didUpdateWidget(covariant RiveTimerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sideEffects != widget.sideEffects) {
      _sub?.cancel();
      _sub = widget.sideEffects.listen(_onSideEffect);
    }
    _apply();
  }

  void _onSideEffect(TimerSideEffect effect) {
    final c = _controller;
    if (c == null) return;
    switch (effect) {
      case FinishReached():
        c.fireFinish();
    }
  }

  void _apply() {
    final c = _controller;
    if (c == null) return;
    final s = widget.state;
    switch (s) {
      case Idle():
        c.setProgress(0.0);
        c.setOvertime(0.0);
        c.setPaused(false);
        if (!_wasIdle) {
          c.fireReset();
          _wasIdle = true;
        }
      case Running():
        c.setProgress(s.progress);
        c.setOvertime(s.overtimeSec.toDouble());
        c.setPaused(s.isPaused);
        _wasIdle = false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controllerFactory != null) {
      // Test mode — render a placeholder; the controller is the device under test.
      return const SizedBox.expand();
    }
    return rive.RiveAnimation.asset(
      widget.assetPath,
      artboard: widget.artboard,
      stateMachines: const [kStateMachineName],
      onInit: _onRiveInit,
    );
  }

  void _onRiveInit(rive.Artboard artboard) {
    final smc = rive.StateMachineController.fromArtboard(artboard, kStateMachineName);
    if (smc == null) return;
    artboard.addController(smc);
    _controller = _DefaultRiveTimerController(smc);
    _apply();
  }
}

class _DefaultRiveTimerController implements RiveTimerController {
  _DefaultRiveTimerController(this._smc)
      : _progress = _smc.findInput<double>(kInputProgress) as rive.SMINumber?,
        _overtime = _smc.findInput<double>(kInputOvertime) as rive.SMINumber?,
        _paused = _smc.findInput<bool>(kInputPaused) as rive.SMIBool?,
        _finish = _smc.findInput<bool>(kTriggerFinish) as rive.SMITrigger?,
        _reset = _smc.findInput<bool>(kTriggerReset) as rive.SMITrigger?;

  final rive.StateMachineController _smc;
  final rive.SMINumber? _progress;
  final rive.SMINumber? _overtime;
  final rive.SMIBool? _paused;
  final rive.SMITrigger? _finish;
  final rive.SMITrigger? _reset;

  @override
  void setProgress(double v) => _progress?.value = v;
  @override
  void setOvertime(double v) => _overtime?.value = v;
  @override
  void setPaused(bool v) => _paused?.value = v;
  @override
  void fireFinish() => _finish?.fire();
  @override
  void fireReset() => _reset?.fire();
}
```

- [ ] **Step 5: Run — expect pass**

Run: `flutter test test/presentation/timer/rive_timer_view_test.dart`
Expected: All passed. If a Rive API name differs from above (e.g., `findInput`/`SMINumber`), adjust to the version of `rive` resolved in `pubspec.lock` — the `_DefaultRiveTimerController` is exercised only at runtime, not in tests.

- [ ] **Step 6: Commit**

```bash
git add lib/presentation/timer/rive_timer_controller.dart lib/presentation/timer/rive_timer_view.dart test/presentation/timer/rive_timer_view_test.dart
git commit -m "Add RiveTimerView with injectable controller seam"
```

---

## Chunk 5: Timer Screen

### Task 14: Presentation — DurationChips and TimerScreen

**Files:**
- Create: `lib/presentation/timer/duration_chips.dart`
- Create: `lib/presentation/timer/timer_screen.dart`
- Create: `test/presentation/timer/timer_screen_test.dart`

Responsibilities:
- `DurationChips`: stateless widget showing six preset chips; calls `onSelected(int)`.
- `TimerScreen`: composes `RiveTimerView`, `DurationChips`, Start/Pause/Reset/Done buttons; manages route-scoped `BlocProvider<TimerBloc>`; observes app lifecycle via `WidgetsBindingObserver`; honors `FinishReached` side-effects by calling `AudioService.playFinishSound()` only when `SettingsRepository.soundEnabled` is true.

- [ ] **Step 1: Write DurationChips and a small test**

`lib/presentation/timer/duration_chips.dart`:
```dart
import 'package:flutter/material.dart';

import '../../domain/timer/preset_durations.dart';

class DurationChips extends StatelessWidget {
  const DurationChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final sec in kPresetDurationsSec)
          ChoiceChip(
            label: Text(_label(sec)),
            selected: sec == selected,
            onSelected: enabled ? (_) => onSelected(sec) : null,
          ),
      ],
    );
  }

  static String _label(int sec) {
    final m = sec ~/ 60;
    return '${m}m';
  }
}
```

`test/presentation/timer/duration_chips_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/presentation/timer/duration_chips.dart';

void main() {
  testWidgets('renders six preset chips and reports selection', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DurationChips(
          selected: 300,
          onSelected: (v) => selected = v,
        ),
      ),
    ));
    expect(find.text('1m'), findsOneWidget);
    expect(find.text('30m'), findsOneWidget);
    await tester.tap(find.text('10m'));
    expect(selected, 600);
  });
}
```

- [ ] **Step 2: Run chips test — expect pass**

Run: `flutter test test/presentation/timer/duration_chips_test.dart`
Expected: All passed.

- [ ] **Step 3: Commit chips**

```bash
git add lib/presentation/timer/duration_chips.dart test/presentation/timer/duration_chips_test.dart
git commit -m "Add DurationChips widget"
```

- [ ] **Step 4: Write failing TimerScreen test — happy path & sound gating**

`test/presentation/timer/timer_screen_test.dart`:
```dart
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
  Future<void> setLastDurationSec(int v) async => duration = v;
  @override
  bool get soundEnabled => sound;
  @override
  Future<void> setSoundEnabled(bool v) async => sound = v;
}

class _MockAudio extends Mock implements AudioService {}

class _NoOpController implements RiveTimerController {
  @override
  void setProgress(double v) {}
  @override
  void setOvertime(double v) {}
  @override
  void setPaused(bool v) {}
  @override
  void fireFinish() {}
  @override
  void fireReset() {}
}

void main() {
  const spec = TimerSpec(id: 'x', name: 'X', rivAssetPath: 'assets/rive/x.riv');

  testWidgets('Start button transitions chips to disabled and shows time', (tester) async {
    final clock = _FixedClock(DateTime(2026, 5, 5, 12));
    final ticks = StreamController<DateTime>.broadcast();
    final audio = _MockAudio();
    when(() => audio.playFinishSound()).thenAnswer((_) async {});
    await tester.pumpWidget(MaterialApp(
      home: TimerScreen(
        spec: spec,
        clock: clock,
        ticker: () => ticks.stream,
        engine: const DefaultTimerEngine(),
        settings: _StubSettings(),
        audio: audio,
        controllerFactory: _NoOpController.new,
      ),
    ));
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
    await ticks.close();
  });

  testWidgets('FinishReached plays sound when soundEnabled=true', (tester) async {
    final clock = _FixedClock(DateTime(2026, 5, 5, 12));
    final ticks = StreamController<DateTime>.broadcast();
    final audio = _MockAudio();
    when(() => audio.playFinishSound()).thenAnswer((_) async {});
    await tester.pumpWidget(MaterialApp(
      home: TimerScreen(
        spec: spec,
        clock: clock,
        ticker: () => ticks.stream,
        engine: const DefaultTimerEngine(),
        settings: _StubSettings(duration: 1, sound: true),
        audio: audio,
        controllerFactory: _NoOpController.new,
      ),
    ));
    // Tap the 1-second... actually 1m is the smallest preset; use the existing default and force tick.
    await tester.tap(find.text('Start'));
    await tester.pump();
    ticks.add(DateTime(2026, 5, 5, 12).add(const Duration(seconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
    verify(() => audio.playFinishSound()).called(1);
    await ticks.close();
  });

  testWidgets('FinishReached does NOT play sound when soundEnabled=false', (tester) async {
    final clock = _FixedClock(DateTime(2026, 5, 5, 12));
    final ticks = StreamController<DateTime>.broadcast();
    final audio = _MockAudio();
    when(() => audio.playFinishSound()).thenAnswer((_) async {});
    await tester.pumpWidget(MaterialApp(
      home: TimerScreen(
        spec: spec,
        clock: clock,
        ticker: () => ticks.stream,
        engine: const DefaultTimerEngine(),
        settings: _StubSettings(sound: false),
        audio: audio,
        controllerFactory: _NoOpController.new,
      ),
    ));
    await tester.tap(find.text('Start'));
    await tester.pump();
    ticks.add(DateTime(2026, 5, 5, 12).add(const Duration(seconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
    verifyNever(() => audio.playFinishSound());
    await ticks.close();
  });
}
```

- [ ] **Step 5: Run — expect failure**

Run: `flutter test test/presentation/timer/timer_screen_test.dart`
Expected: FAIL.

- [ ] **Step 6: Implement TimerScreen**

`lib/presentation/timer/timer_screen.dart`:
```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/wall_clock.dart';
import '../../domain/entities/timer_spec.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/services/audio_service.dart';
import '../../domain/timer/timer_engine.dart';
import '../../domain/timer/timer_event.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import 'duration_chips.dart';
import 'rive_timer_controller.dart';
import 'rive_timer_view.dart';
import 'timer_bloc.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.spec,
    required this.clock,
    required this.ticker,
    required this.engine,
    required this.settings,
    required this.audio,
    this.controllerFactory,
  });

  final TimerSpec spec;
  final WallClock clock;
  final Ticker ticker;
  final TimerEngine engine;
  final SettingsRepository settings;
  final AudioService audio;
  final RiveTimerControllerFactory? controllerFactory;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  late final TimerBloc _bloc;
  StreamSubscription<TimerSideEffect>? _sideEffectsSub;

  @override
  void initState() {
    super.initState();
    _bloc = TimerBloc(
      engine: widget.engine,
      clock: widget.clock,
      ticker: widget.ticker,
      initialDurationSec: widget.settings.lastDurationSec,
    );
    _sideEffectsSub = _bloc.sideEffects.listen(_onSideEffect);
    WidgetsBinding.instance.addObserver(this);
  }

  void _onSideEffect(TimerSideEffect effect) {
    switch (effect) {
      case FinishReached():
        if (widget.settings.soundEnabled) {
          widget.audio.playFinishSound();
        }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _bloc.add(AppResumed(widget.clock.now()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sideEffectsSub?.cancel();
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TimerBloc>.value(
      value: _bloc,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.spec.name)),
        body: BlocBuilder<TimerBloc, TimerState>(
          builder: (context, state) {
            return Column(
              children: [
                Expanded(
                  child: RiveTimerView(
                    state: state,
                    sideEffects: _bloc.sideEffects,
                    assetPath: widget.spec.rivAssetPath,
                    artboard: widget.spec.artboard,
                    controllerFactory: widget.controllerFactory,
                  ),
                ),
                _Readout(state: state),
                if (state is Idle)
                  DurationChips(
                    selected: state.durationSec,
                    onSelected: (sec) {
                      _bloc.add(DurationSelected(sec));
                      widget.settings.setLastDurationSec(sec);
                    },
                  ),
                _Controls(bloc: _bloc, state: state, clock: widget.clock),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.state});
  final TimerState state;
  @override
  Widget build(BuildContext context) {
    final text = switch (state) {
      Idle(:final durationSec) => _fmt(durationSec * 1000),
      Running r when r.remainingMs >= 0 => _fmt(r.remainingMs),
      Running r => '+${_fmt(-r.remainingMs)}',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
    );
  }

  static String _fmt(int ms) {
    final s = (ms / 1000).round();
    final m = s ~/ 60;
    final r = s % 60;
    return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.bloc, required this.state, required this.clock});
  final TimerBloc bloc;
  final TimerState state;
  final WallClock clock;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (state is Idle)
            ElevatedButton(
              onPressed: () => bloc.add(Started(
                durationSec: (state as Idle).durationSec,
                startedAt: clock.now(),
              )),
              child: const Text('Start'),
            ),
          if (state is Running) ...[
            ElevatedButton(
              onPressed: () => bloc.add(
                (state as Running).isPaused ? Resumed(clock.now()) : Paused(clock.now()),
              ),
              child: Text((state as Running).isPaused ? 'Resume' : 'Pause'),
            ),
            ElevatedButton(
              onPressed: () => bloc.add(const ResetRequested()),
              child: const Text('Reset'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 7: Run — expect pass**

Run: `flutter test test/presentation/timer/timer_screen_test.dart`
Expected: All passed.

- [ ] **Step 8: Commit**

```bash
git add lib/presentation/timer/timer_screen.dart test/presentation/timer/timer_screen_test.dart
git commit -m "Add TimerScreen with route-scoped Bloc, lifecycle hookup, sound gating"
```

---

## Chunk 6: Gallery

### Task 15: Presentation — GalleryRotationCubit

**Files:**
- Create: `lib/presentation/gallery/gallery_rotation_state.dart`
- Create: `lib/presentation/gallery/gallery_rotation_cubit.dart`
- Create: `test/presentation/gallery/gallery_rotation_cubit_test.dart`

Responsibility: track which visible card index is currently previewing; advance on completion; clear when no cards visible.

- [ ] **Step 1: Write failing tests**

`test/presentation/gallery/gallery_rotation_cubit_test.dart`:
```dart
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/presentation/gallery/gallery_rotation_cubit.dart';
import 'package:visual_timer/presentation/gallery/gallery_rotation_state.dart';

void main() {
  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'starts with no active index',
    build: GalleryRotationCubit.new,
    verify: (c) => expect(c.state.activeIndex, isNull),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'first card to become visible becomes active',
    build: GalleryRotationCubit.new,
    act: (c) => c.setVisibility(2, true),
    verify: (c) => expect(c.state.activeIndex, 2),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'advance moves to next visible index in sorted order',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(2, true);
      c.setVisibility(1, true);
      c.advance();
    },
    verify: (c) => expect(c.state.activeIndex, 1),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'advance wraps from last to first visible index',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(1, true);
      c.advance(); // 0 -> 1
      c.advance(); // 1 -> 0
    },
    verify: (c) => expect(c.state.activeIndex, 0),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'when active card becomes invisible, picks another visible card',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(1, true);
      c.setVisibility(0, false);
    },
    verify: (c) => expect(c.state.activeIndex, 1),
  );

  blocTest<GalleryRotationCubit, GalleryRotationState>(
    'with no visible cards, activeIndex is null',
    build: GalleryRotationCubit.new,
    act: (c) {
      c.setVisibility(0, true);
      c.setVisibility(0, false);
    },
    verify: (c) => expect(c.state.activeIndex, isNull),
  );
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/presentation/gallery/gallery_rotation_cubit_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement state**

`lib/presentation/gallery/gallery_rotation_state.dart`:
```dart
import 'package:flutter/foundation.dart';

@immutable
class GalleryRotationState {
  const GalleryRotationState({required this.visible, this.activeIndex});

  /// Sorted list of visible card indices (top-to-bottom, left-to-right == ascending index).
  final List<int> visible;
  final int? activeIndex;

  GalleryRotationState copyWith({List<int>? visible, int? activeIndex, bool clearActive = false}) =>
      GalleryRotationState(
        visible: visible ?? this.visible,
        activeIndex: clearActive ? null : (activeIndex ?? this.activeIndex),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GalleryRotationState &&
          listEquals(other.visible, visible) &&
          other.activeIndex == activeIndex;
  @override
  int get hashCode => Object.hash(Object.hashAll(visible), activeIndex);
}
```

- [ ] **Step 4: Implement cubit**

`lib/presentation/gallery/gallery_rotation_cubit.dart`:
```dart
import 'package:flutter_bloc/flutter_bloc.dart';

import 'gallery_rotation_state.dart';

class GalleryRotationCubit extends Cubit<GalleryRotationState> {
  GalleryRotationCubit() : super(const GalleryRotationState(visible: []));

  void setVisibility(int index, bool isVisible) {
    final next = [...state.visible];
    if (isVisible && !next.contains(index)) next.add(index);
    if (!isVisible) next.remove(index);
    next.sort();

    int? active = state.activeIndex;
    if (active != null && !next.contains(active)) active = null;
    if (active == null && next.isNotEmpty) active = next.first;

    emit(GalleryRotationState(visible: next, activeIndex: active));
  }

  void advance() {
    if (state.visible.isEmpty) return;
    final current = state.activeIndex;
    if (current == null) {
      emit(state.copyWith(activeIndex: state.visible.first));
      return;
    }
    final pos = state.visible.indexOf(current);
    final nextPos = (pos + 1) % state.visible.length;
    emit(state.copyWith(activeIndex: state.visible[nextPos]));
  }
}
```

- [ ] **Step 5: Run — expect pass**

Run: `flutter test test/presentation/gallery/gallery_rotation_cubit_test.dart`
Expected: All passed.

- [ ] **Step 6: Commit**

```bash
git add lib/presentation/gallery test/presentation/gallery
git commit -m "Add GalleryRotationCubit"
```

---

### Task 16: Presentation — GalleryCard and GalleryScreen

**Files:**
- Create: `lib/presentation/gallery/gallery_card.dart`
- Create: `lib/presentation/gallery/gallery_screen.dart`

`GalleryCard` runs an internal preview lifecycle when it is the active index. The preview cycle is `prestart_idle → countdown → finish → overtime → reset → prestart_idle`, taking ~8s. We drive this with a synthetic `TimerState` sequence using a local timer; we reuse `RiveTimerView` so the same Rive contract is exercised.

Implementation strategy: a small helper `PreviewCycle` that yields a `Stream<({TimerState state, bool emitFinish})>` over ~8s and notifies completion. When notified, the card calls back to the cubit to `advance()`.

- [ ] **Step 1: Write the preview cycle helper**

`lib/presentation/gallery/preview_cycle.dart`:
```dart
import 'dart:async';

import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';

/// Simulates the timer lifecycle visually for gallery cards.
/// Total duration ~8s: idle dwell (300ms) → countdown 6s → finish (300ms dwell) → overtime ramp 2s → done.
class PreviewCycle {
  PreviewCycle();
  static const totalSec = 8;

  Stream<TimerState> states({DateTime? startedAt}) async* {
    final start = startedAt ?? DateTime(2026, 5, 5);
    yield const Idle(60);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Countdown: emit progress samples ~30fps for 6s.
    const countdownMs = 6000;
    final tickMs = 33;
    for (var t = 0; t <= countdownMs; t += tickMs) {
      yield Running(
        startedAt: start,
        durationSec: 60,
        elapsedMs: (t / countdownMs * 60000).round(),
        finishFired: false,
        isPaused: false,
      );
      await Future<void>.delayed(Duration(milliseconds: tickMs));
    }
    // Finish dwell.
    yield Running(
      startedAt: start,
      durationSec: 60,
      elapsedMs: 60000,
      finishFired: true,
      isPaused: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    // Overtime ramp 2s.
    const overtimeMs = 2000;
    for (var t = 0; t <= overtimeMs; t += tickMs) {
      yield Running(
        startedAt: start,
        durationSec: 60,
        elapsedMs: 60000 + t,
        finishFired: true,
        isPaused: false,
      );
      await Future<void>.delayed(Duration(milliseconds: tickMs));
    }
  }

  /// One-shot side-effect: a single FinishReached at the zero crossing.
  StreamController<TimerSideEffect> sideEffectsController() =>
      StreamController<TimerSideEffect>.broadcast();
}
```

- [ ] **Step 2: Implement GalleryCard**

`lib/presentation/gallery/gallery_card.dart`:
```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../domain/entities/timer_spec.dart';
import '../../domain/timer/timer_side_effect.dart';
import '../../domain/timer/timer_state.dart';
import '../timer/rive_timer_view.dart';
import 'preview_cycle.dart';

class GalleryCard extends StatefulWidget {
  const GalleryCard({
    super.key,
    required this.index,
    required this.spec,
    required this.isActive,
    required this.onVisibilityChanged,
    required this.onCycleComplete,
    required this.onTap,
    this.controllerFactory,
  });

  final int index;
  final TimerSpec spec;
  final bool isActive;
  final void Function(int index, bool isVisible) onVisibilityChanged;
  final VoidCallback onCycleComplete;
  final VoidCallback onTap;
  final RiveTimerControllerFactory? controllerFactory;

  @override
  State<GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<GalleryCard> {
  final _effects = StreamController<TimerSideEffect>.broadcast();
  TimerState _state = const Idle(60);
  StreamSubscription<TimerState>? _sub;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _startCycle();
  }

  @override
  void didUpdateWidget(covariant GalleryCard old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) _startCycle();
    if (!widget.isActive && old.isActive) _stopCycle();
  }

  void _startCycle() {
    _sub?.cancel();
    final cycle = PreviewCycle();
    var firedFinish = false;
    _sub = cycle.states().listen((s) {
      setState(() => _state = s);
      if (!firedFinish && s is Running && s.finishFired) {
        firedFinish = true;
        _effects.add(const FinishReached());
      }
    }, onDone: () {
      setState(() => _state = const Idle(60));
      widget.onCycleComplete();
    });
  }

  void _stopCycle() {
    _sub?.cancel();
    _sub = null;
    setState(() => _state = const Idle(60));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _effects.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('gallery-card-${widget.index}'),
      onVisibilityChanged: (info) =>
          widget.onVisibilityChanged(widget.index, info.visibleFraction >= 0.5),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AspectRatio(
          aspectRatio: 1,
          child: Card(
            child: Column(
              children: [
                Expanded(
                  child: RiveTimerView(
                    state: _state,
                    sideEffects: _effects.stream,
                    assetPath: widget.spec.rivAssetPath,
                    artboard: widget.spec.artboard,
                    controllerFactory: widget.controllerFactory,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(widget.spec.name),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: Implement GalleryScreen**

`lib/presentation/gallery/gallery_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/wall_clock.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/timer_catalog_repository.dart';
import '../../domain/services/audio_service.dart';
import '../../domain/timer/timer_engine.dart';
import '../timer/timer_bloc.dart';
import '../timer/timer_screen.dart';
import '../timer/rive_timer_view.dart';
import 'gallery_card.dart';
import 'gallery_rotation_cubit.dart';
import 'gallery_rotation_state.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({
    super.key,
    required this.catalog,
    required this.clock,
    required this.ticker,
    required this.engine,
    required this.settings,
    required this.audio,
    this.controllerFactory,
  });

  final TimerCatalogRepository catalog;
  final WallClock clock;
  final Ticker ticker;
  final TimerEngine engine;
  final SettingsRepository settings;
  final AudioService audio;
  final RiveTimerControllerFactory? controllerFactory;

  @override
  Widget build(BuildContext context) {
    final specs = catalog.all();
    return BlocProvider<GalleryRotationCubit>(
      create: (_) => GalleryRotationCubit(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('VisualTimer'),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => Navigator.of(context).pushNamed('/settings'),
            ),
          ],
        ),
        body: BlocBuilder<GalleryRotationCubit, GalleryRotationState>(
          builder: (context, rotState) => GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1,
            ),
            itemCount: specs.length,
            itemBuilder: (context, i) => GalleryCard(
              index: i,
              spec: specs[i],
              isActive: rotState.activeIndex == i,
              controllerFactory: controllerFactory,
              onVisibilityChanged: (idx, vis) =>
                  context.read<GalleryRotationCubit>().setVisibility(idx, vis),
              onCycleComplete: () => context.read<GalleryRotationCubit>().advance(),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TimerScreen(
                  spec: specs[i],
                  clock: clock,
                  ticker: ticker,
                  engine: engine,
                  settings: settings,
                  audio: audio,
                  controllerFactory: controllerFactory,
                ),
              )),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Verify analyzer**

Run: `flutter analyze`
Expected: No issues. (No widget tests for GalleryScreen at this stage — exercised by the integration test in Task 20.)

- [ ] **Step 5: Commit**

```bash
git add lib/presentation/gallery
git commit -m "Add GalleryCard, GalleryScreen, and PreviewCycle helper"
```

---

## Chunk 7: Settings & Composition Root

### Task 17: Presentation — SettingsCubit and SettingsScreen

**Files:**
- Create: `lib/presentation/settings/settings_cubit.dart`
- Create: `lib/presentation/settings/settings_screen.dart`
- Create: `test/presentation/settings/settings_cubit_test.dart`

- [ ] **Step 1: Write failing test**

`test/presentation/settings/settings_cubit_test.dart`:
```dart
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/domain/repositories/settings_repository.dart';
import 'package:visual_timer/presentation/settings/settings_cubit.dart';

class _StubRepo implements SettingsRepository {
  bool sound = true;
  int dur = 300;
  @override
  bool get soundEnabled => sound;
  @override
  Future<void> setSoundEnabled(bool v) async => sound = v;
  @override
  int get lastDurationSec => dur;
  @override
  Future<void> setLastDurationSec(int v) async => dur = v;
}

void main() {
  blocTest<SettingsCubit, bool>(
    'initial state reflects repository value',
    build: () => SettingsCubit(_StubRepo()..sound = false),
    verify: (c) => expect(c.state, isFalse),
  );

  blocTest<SettingsCubit, bool>(
    'toggleSound flips and persists',
    build: () => SettingsCubit(_StubRepo()),
    act: (c) => c.toggleSound(false),
    expect: () => [false],
  );
}
```

- [ ] **Step 2: Run — expect failure**

Run: `flutter test test/presentation/settings/settings_cubit_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement cubit**

`lib/presentation/settings/settings_cubit.dart`:
```dart
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/settings_repository.dart';

class SettingsCubit extends Cubit<bool> {
  SettingsCubit(this._repo) : super(_repo.soundEnabled);
  final SettingsRepository _repo;

  Future<void> toggleSound(bool value) async {
    await _repo.setSoundEnabled(value);
    emit(value);
  }
}
```

- [ ] **Step 4: Implement screen**

`lib/presentation/settings/settings_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, bool>(
        builder: (context, soundEnabled) => SwitchListTile(
          title: const Text('Sound on finish'),
          value: soundEnabled,
          onChanged: (v) => context.read<SettingsCubit>().toggleSound(v),
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Run — expect pass**

Run: `flutter test test/presentation/settings/settings_cubit_test.dart`
Expected: All passed.

- [ ] **Step 6: Commit**

```bash
git add lib/presentation/settings test/presentation/settings
git commit -m "Add SettingsCubit and SettingsScreen"
```

---

### Task 18: Composition root, app, and bundled assets

**Files:**
- Modify: `lib/main.dart`
- Create: `lib/presentation/app.dart`
- Modify: `pubspec.yaml` (assets section)
- Create: `assets/audio/finish.mp3` (placeholder)
- Create: 3 placeholder `.riv` files in `assets/rive/`
- Modify: `lib/data/repositories/bundled_timer_catalog_repository.dart` (populate list)

- [ ] **Step 1: Add assets to pubspec.yaml**

Under `flutter:` add:
```yaml
  assets:
    - assets/audio/
    - assets/rive/
```

- [ ] **Step 2: Add placeholder asset files**

Create three placeholder files so the build does not fail. These must be replaced with real content by a designer; the file structure and naming is what's load-bearing.

```bash
mkdir -p assets/audio assets/rive
# Placeholder finish.mp3 — replace with real asset before shipping.
printf '' > assets/audio/finish.mp3
# Placeholder .riv files — replace with real assets authored to the Rive contract.
printf '' > assets/rive/sand.riv
printf '' > assets/rive/candle.riv
printf '' > assets/rive/orbit.riv
```

Add a NOTE file:
`assets/PLACEHOLDERS.md`:
```
These asset files are zero-byte placeholders. Before shipping, replace with:
- assets/audio/finish.mp3 — short (<1.5s) finish tone
- assets/rive/{sand,candle,orbit}.riv — Rive files exposing the "OverTimer" state machine and a default ViewModel marked **Exported** (required by `DataBind.auto()`) per docs/superpowers/specs/2026-05-04-visual-timer-design.md
```

- [ ] **Step 3: Populate bundled catalog**

Update `lib/data/repositories/bundled_timer_catalog_repository.dart`:
```dart
@override
List<TimerSpec> all() => const <TimerSpec>[
      TimerSpec(id: 'sand', name: 'Sand', rivAssetPath: 'assets/rive/sand.riv'),
      TimerSpec(id: 'candle', name: 'Candle', rivAssetPath: 'assets/rive/candle.riv'),
      TimerSpec(id: 'orbit', name: 'Orbit', rivAssetPath: 'assets/rive/orbit.riv'),
    ];
```

- [ ] **Step 4: Implement app shell**

`lib/presentation/app.dart`:
```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/wall_clock.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/repositories/timer_catalog_repository.dart';
import '../domain/services/audio_service.dart';
import '../domain/timer/timer_engine.dart';
import 'gallery/gallery_screen.dart';
import 'settings/settings_cubit.dart';
import 'settings/settings_screen.dart';
import 'timer/rive_timer_view.dart';
import 'timer/timer_bloc.dart';

class VisualTimerApp extends StatelessWidget {
  const VisualTimerApp({
    super.key,
    required this.clock,
    required this.settings,
    required this.catalog,
    required this.audio,
    this.controllerFactory,
  });

  final WallClock clock;
  final SettingsRepository settings;
  final TimerCatalogRepository catalog;
  final AudioService audio;

  /// Test-only seam: when supplied, all RiveTimerView instances bypass
  /// real .riv asset loading and use this controller. Production passes null.
  final RiveTimerControllerFactory? controllerFactory;

  @override
  Widget build(BuildContext context) {
    final engine = const DefaultTimerEngine();
    Stream<DateTime> tickerSource() =>
        Stream<DateTime>.periodic(const Duration(milliseconds: 100), (_) => clock.now());
    return BlocProvider<SettingsCubit>(
      create: (_) => SettingsCubit(settings),
      child: MaterialApp(
        title: 'VisualTimer',
        theme: ThemeData(useMaterial3: true),
        darkTheme: ThemeData.dark(useMaterial3: true),
        routes: {
          '/settings': (_) => const SettingsScreen(),
        },
        home: GalleryScreen(
          catalog: catalog,
          clock: clock,
          ticker: tickerSource,
          engine: engine,
          settings: settings,
          audio: audio,
          controllerFactory: controllerFactory,
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Replace main.dart**

`lib/main.dart`:
```dart
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/bundled_timer_catalog_repository.dart';
import 'data/repositories/shared_prefs_settings_repository.dart';
import 'data/services/audioplayers_audio_service.dart';
import 'data/system_wall_clock.dart';
import 'presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(VisualTimerApp(
    clock: const SystemWallClock(),
    settings: SharedPrefsSettingsRepository(prefs),
    catalog: const BundledTimerCatalogRepository(),
    audio: AudioPlayersAudioService(),
  ));
}
```

- [ ] **Step 6: Verify build**

Run: `flutter analyze && flutter test`
Expected: No issues; all tests pass.

- [ ] **Step 7: Commit**

```bash
git add pubspec.yaml lib/main.dart lib/presentation/app.dart lib/data/repositories/bundled_timer_catalog_repository.dart assets
git commit -m "Wire composition root, bundle 3 placeholder timers, asset declarations"
```

---

## Chunk 8: Integration Tests

### Task 19: Integration test — gallery → timer flow

**Files:**
- Create: `integration_test/gallery_to_timer_test.dart`
- Modify: `pubspec.yaml` (add `integration_test` dev dep)

This test exercises the full flow with placeholder `.riv` files. Since the placeholders are zero-byte, we pass a no-op `RiveTimerController` factory through `VisualTimerApp.controllerFactory` (already plumbed in Task 18), which threads through `GalleryScreen` → `GalleryCard`/`TimerScreen` → `RiveTimerView`. When set, `RiveTimerView` skips real asset loading.

- [ ] **Step 1: Add integration_test dev dep**

```bash
flutter pub add --dev integration_test --sdk=flutter
```

- [ ] **Step 2: Write the integration test**

`integration_test/gallery_to_timer_test.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visual_timer/data/repositories/bundled_timer_catalog_repository.dart';
import 'package:visual_timer/data/repositories/shared_prefs_settings_repository.dart';
import 'package:visual_timer/data/system_wall_clock.dart';
import 'package:visual_timer/domain/services/audio_service.dart';
import 'package:visual_timer/presentation/app.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';

class _NoopAudio implements AudioService {
  @override
  Future<void> playFinishSound() async {}
}

class _NoopRiveController implements RiveTimerController {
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('gallery → timer screen → start', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(VisualTimerApp(
      clock: const SystemWallClock(),
      settings: SharedPrefsSettingsRepository(prefs),
      catalog: const BundledTimerCatalogRepository(),
      audio: _NoopAudio(),
      controllerFactory: _NoopRiveController.new,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Sand'), findsOneWidget);
    await tester.tap(find.text('Sand'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Start'), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run integration test**

Run: `flutter test integration_test/gallery_to_timer_test.dart -d <device-id>`
Expected: All passed. The `_NoopRiveController` factory bypasses `.riv` asset loading entirely (see `RiveTimerView.build` — when `controllerFactory != null`, it returns a `SizedBox.expand()` instead of a `RiveWidget`).

- [ ] **Step 4: Commit**

```bash
git add integration_test pubspec.yaml pubspec.lock
git commit -m "Add gallery-to-timer integration test"
```

---

### Task 20: Final verification and README

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Run full test suite**

Run: `flutter analyze && flutter test`
Expected: No issues; all tests pass.

- [ ] **Step 2: Update README.md**

Replace the placeholder content with:
```markdown
# VisualTimer

A Flutter app showcasing a curated set of visually distinct timers, each driven by a Rive animation conforming to one shared state-machine contract.

## Architecture

Three layers — `domain` (pure Dart, framework-free), `data` (concrete I/O), `presentation` (Flutter + flutter_bloc). See `docs/superpowers/specs/2026-05-04-visual-timer-design.md` for full design.

## Adding a new timer

1. Author a `.riv` file exposing a state machine named `OverTimer` per the contract in `lib/core/rive_contract.dart`.
2. Drop it under `assets/rive/`.
3. Add one `TimerSpec` entry in `lib/data/repositories/bundled_timer_catalog_repository.dart`.

No Dart code beyond that entry should be needed.

## Running

```
flutter run
```

## Testing

```
flutter test
flutter test integration_test/
```

### Manual QA (not covered by automated tests)

The integration test bypasses real Rive asset loading via a no-op controller, and audio playback is stubbed in unit tests. The following must be verified by hand against a device build:

- Real `.riv` assets load and animate correctly through the full lifecycle (`prestart_idle → countdown → finish → overtime → reset`).
- Pause/resume holds the Rive animation at the right frame and resumes cleanly.
- Finish sound plays once at the foreground zero crossing when sound is enabled, and never plays on resume into already-overrun state.
- App backgrounded mid-countdown returns with correct remaining/overrun within ~100ms of wall clock.
- Gallery rotation: visible cards take turns previewing (~8s each) top-to-bottom, left-to-right; offscreen cards stay paused.
```

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "Update README with architecture overview and add-a-timer instructions"
```

---

## Success criteria (verification at the end)

Before declaring v1 complete, verify each of these from the spec:

- [ ] Adding a new bundled timer requires only a `TimerSpec` entry + `.riv` asset (no per-timer Dart).
- [ ] Backgrounded mid-countdown, app resumed → correct remaining/overrun within ~100ms (manual test against device clock).
- [ ] `TimerBloc` multi-instance independence test passes (Task 12).
- [ ] Foreground zero crossing fires exactly one `finish` Rive trigger (covered by `RiveTimerView` widget test, Task 13) and at most one finish sound (covered by `TimerScreen` widget tests, Task 14).
- [ ] `flutter analyze` clean; full `flutter test` green.

## Notes for executor

- If a step fails, do NOT skip ahead — diagnose the root cause. Reference superpowers:systematic-debugging if needed.
- The `rive` package's API around `findInput`/`SMINumber`/`SMIBool`/`SMITrigger` may have shifted between versions; if the `_DefaultRiveTimerController` doesn't compile against the resolved version, adapt the names but keep the `RiveTimerController` interface unchanged — that's the test seam.
- Placeholder `.riv` and `.mp3` assets exist only to satisfy the build. Real assets are authored separately and dropped in.
- Use superpowers:verification-before-completion before claiming each task done.
