# RiveTimerView Implementation Plan (Rive 0.14.6 + Data Binding)

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement Chunk 4 / Task 13 of the v1 plan (`RiveTimerController` interface, `RiveTimerView` widget) against the Rive 0.14.6 runtime that is actually resolved in `pubspec.lock`, using **Rive Data Binding (View Models)** — not the deprecated state-machine Inputs API the original v1 plan named. The spec was updated in the same change-set to lock Data Binding as the v1 contract; this plan implements that contract.

**Architecture:** The abstract `RiveTimerController` interface (the test seam) is API-agnostic and unchanged from the original plan. The production wiring uses Rive 0.14.6's `RiveWidgetBuilder` to load the `.riv` asynchronously and bind a default ViewModel via `dataBind: DataBind.auto()`. When the file is loaded, `RiveLoaded.viewModelInstance` is non-null; we look up the five named properties on it (`vmi.number('progress')`, `.number('overtime')`, `.boolean('paused')`, `.trigger('finish')`, `.trigger('reset')`) and stash them in a private `_DefaultRiveTimerController`. Numbers and booleans set `.value`; triggers call `.trigger()` (note: not `.fire()` — that's the deprecated Inputs API). The widget test path is unchanged from the original plan: when `controllerFactory` is supplied, the widget skips the real Rive widget tree (returns `SizedBox.expand()`) and the injected fake controller is the device under test.

**Tech Stack:** Flutter, Dart 3, `rive: ^0.14.6` (resolved 0.14.6) and transitively `rive_native: 0.1.6` (`Factory.flutter` renderer, `FileLoader.fromAsset`, `RiveWidgetBuilder`, `RiveWidget`, `StateMachineNamed`, `DataBind.auto()`, `ViewModelInstance`, `ViewModelInstanceNumber`, `ViewModelInstanceBoolean`, `ViewModelInstanceTrigger`).

**Why this plan exists separately:** The previous attempt at Task 13 was discarded (uncommitted) because the legacy API names compiled in the original plan don't exist in 0.14.6. PR #30 ships Task 12 only. This plan replaces the contents of Task 13 in `docs/superpowers/plans/2026-05-05-visual-timer-v1.md`; everything else in that document is still accurate. The same change-set updates the spec to make Data Binding the v1 contract (closes tripleli/VisualTimers#15).

**Pre-reading (read before starting):**
- `docs/superpowers/specs/2026-05-04-visual-timer-design.md` — §"Rive state-machine contract" (locked v1 contract: `Timer` state machine; default ViewModel marked **Exported** with `progress`/`overtime` Number, `paused` Boolean, `finish`/`reset` Trigger properties).
- `lib/core/rive_contract.dart` — the constants you must use; never hardcode Rive strings. Constant names retain the `kInput*` / `kTrigger*` form for diff continuity; values are property paths on the default ViewModel.
- `lib/domain/timer/timer_state.dart` — `Idle`, `Running` (note: `Running.progress` already clamps; `Running.overtimeSec` is `int`).
- `lib/domain/timer/timer_side_effect.dart` — sealed type, single variant `FinishReached` today.
- The original v1 plan's Task 13, for context on the test shape (the test file is reproduced verbatim below).

**Pre-reading (Rive 0.14.6 API surface — paths in pub-cache):**
- `rive-0.14.6/lib/src/widgets/rive_builder.dart` — `RiveWidgetBuilder`, `RiveLoading`/`RiveLoaded`/`RiveFailed`. Note `RiveLoaded.viewModelInstance` is non-null when `dataBind` is supplied.
- `rive-0.14.6/lib/src/widgets/rive_widget.dart` — `RiveWidget(controller: ...)`.
- `rive-0.14.6/lib/src/models/data_bind.dart` — sealed `DataBind` with `DataBind.auto()` / `byName(...)` / `byInstance(...)`.
- `rive-0.14.6/lib/src/painters/widget_controller.dart` — `RiveWidgetController.dataBind(...)` (called by `RiveWidgetBuilder`; throws `RiveDataBindException` if the default VM is not exported).
- `rive-0.14.6/lib/src/file_loader.dart` — `FileLoader.fromAsset(path, riveFactory: ...)`.
- `rive_native-0.1.6/lib/src/rive.dart` — `abstract interface class ViewModelInstance` (`number`/`boolean`/`trigger` returning `ViewModelInstanceNumber/Boolean/Trigger`), `abstract interface class ViewModelInstanceTrigger` (`.trigger()`), `abstract class Factory` (`Factory.flutter` — use this; doesn't require `await RiveNative.init()` in `main()`). Locate via `find $(dart pub cache) -path '*rive_native*' -name rive.dart` if pub-cache layout differs.

---

## Architecture diagrams

### Class diagram

```mermaid
classDiagram
    class TimerBloc {
        +Stream~TimerState~ stream
        +Stream~TimerSideEffect~ sideEffects
        +add(TimerEvent)
    }

    class TimerState {
        <<sealed>>
    }
    class Idle {
        +int durationSec
    }
    class Running {
        +DateTime startedAt
        +int durationSec
        +int elapsedMs
        +bool isPaused
        +bool finishFired
        +double progress
        +int overtimeSec
    }
    TimerState <|-- Idle
    TimerState <|-- Running

    class TimerSideEffect {
        <<sealed>>
    }
    class FinishReached
    TimerSideEffect <|-- FinishReached

    class RiveTimerView {
        +TimerState state
        +Stream~TimerSideEffect~ sideEffects
        +String assetPath
        +RiveTimerControllerFactory? controllerFactory
    }

    class _RiveTimerViewState {
        -RiveTimerController? _controller
        -bool _pendingFinish
        -bool _wasIdle
        -FileLoader? _fileLoader
        -_apply()
        -_onSideEffect(TimerSideEffect)
        -_onLoaded(RiveLoaded)
    }

    class RiveTimerController {
        <<interface>>
        +setProgress(double)
        +setOvertime(double)
        +setPaused(bool)
        +fireFinish()
        +fireReset()
    }

    class _DefaultRiveTimerController {
        -ViewModelInstanceNumber? _progress
        -ViewModelInstanceNumber? _overtime
        -ViewModelInstanceBoolean? _paused
        -ViewModelInstanceTrigger? _finish
        -ViewModelInstanceTrigger? _reset
    }

    class _FakeController {
        +List~double~ progress
        +List~bool~ paused
        +int finishes
        +int resets
    }

    class ViewModelInstance {
        <<rive 0.14.6>>
        +number(name)
        +boolean(name)
        +trigger(name)
    }

    RiveTimerController <|.. _DefaultRiveTimerController
    RiveTimerController <|.. _FakeController : tests only
    RiveTimerView *-- _RiveTimerViewState
    _RiveTimerViewState --> RiveTimerController : drives
    _DefaultRiveTimerController --> ViewModelInstance : wraps
    TimerBloc ..> TimerState : emits
    TimerBloc ..> TimerSideEffect : emits
    RiveTimerView ..> TimerState : consumes
    RiveTimerView ..> TimerSideEffect : consumes
```

### Sequence: production runtime (`controllerFactory == null`)

```mermaid
sequenceDiagram
    autonumber
    participant Bloc as TimerBloc
    participant View as RiveTimerView<br/>(_State)
    participant Builder as RiveWidgetBuilder
    participant Loader as FileLoader.fromAsset
    participant VMI as ViewModelInstance
    participant Ctrl as _DefaultRiveTimerController
    participant SM as Rive State Machine "OverTimer"

    Note over View: initState — controllerFactory is null
    View->>Loader: FileLoader.fromAsset(path, Factory.flutter)
    View->>Bloc: sideEffects.listen(_onSideEffect)

    Note over View,Builder: build()
    View->>Builder: RiveWidgetBuilder(<br/>fileLoader, StateMachineNamed("OverTimer"),<br/>DataBind.auto())

    Bloc-->>View: state = Running(elapsedMs=30000, isPaused=false)
    View->>View: _apply() — _controller still null, no-op

    Builder-->>Loader: async load .riv
    Loader-->>Builder: file ready
    Builder->>VMI: createDefaultViewModelInstance(artboard)
    Builder-->>View: onLoaded(RiveLoaded{viewModelInstance})

    View->>Ctrl: new _DefaultRiveTimerController(vmi)
    Ctrl->>VMI: number("progress"), number("overtime"),<br/>boolean("paused"), trigger("finish"), trigger("reset")
    VMI-->>Ctrl: property handles

    View->>View: _apply() — replays current state
    Ctrl->>SM: progress.value = 0.5
    Ctrl->>SM: overtime.value = 0
    Ctrl->>SM: paused.value = false

    Bloc-->>View: FinishReached
    View->>Ctrl: fireFinish()
    Ctrl->>SM: finish.trigger()

    Bloc-->>View: state = Idle(60)
    View->>View: _apply() — _wasIdle was false
    Ctrl->>SM: progress.value = 0
    Ctrl->>SM: overtime.value = 0
    Ctrl->>SM: paused.value = false
    Ctrl->>SM: reset.trigger()
    Note over View: _wasIdle = true (won't refire on rebuild)
```

### Sequence: pending-finish latch (edge case)

```mermaid
sequenceDiagram
    autonumber
    participant Bloc as TimerBloc
    participant View as _RiveTimerViewState
    participant Builder as RiveWidgetBuilder
    participant Ctrl as _DefaultRiveTimerController

    Note over View: initState — file load starts (async)
    Bloc-->>View: FinishReached arrives BEFORE load completes
    View->>View: _controller == null<br/>→ _pendingFinish = true
    Builder-->>View: onLoaded(...)
    View->>Ctrl: new _DefaultRiveTimerController(vmi)
    View->>View: _apply()
    Note over View: _pendingFinish == true
    View->>Ctrl: fireFinish()  (replayed)
    Note over View: _pendingFinish = false
```

### Sequence: test path (`controllerFactory` injected)

```mermaid
sequenceDiagram
    autonumber
    participant Test as testWidgets
    participant View as _RiveTimerViewState
    participant Fake as _FakeController

    Test->>View: pumpWidget(RiveTimerView(controllerFactory: () => fake))
    View->>Fake: controllerFactory()
    View->>View: _apply()  (initial state)
    Fake-->>Fake: setProgress/setOvertime/setPaused recorded

    Test->>View: state.value = Running(...)
    View->>View: didUpdateWidget → _apply()
    View->>Fake: setProgress(0.5), setOvertime(0), setPaused(false)

    Test->>View: effects.add(FinishReached())
    View->>Fake: fireFinish()  (finishes == 1)

    Test->>View: state.value = Idle(60)
    View->>Fake: fireReset()  (resets >= 1)

    Note over View: build() returns SizedBox.expand()<br/>— RiveWidgetBuilder is never constructed
```

The architectural seam: `controllerFactory` decides at construction time whether the widget runs against real Rive (production) or a recording fake (tests). Both paths funnel through the same `_apply()` / `_onSideEffect()` logic — so the state→property mapping is what's actually under test.

---

## File Structure

- **Create** `lib/presentation/timer/rive_timer_controller.dart` — abstract `RiveTimerController` interface only. No Rive imports here so it's cheap to import from tests and from non-Rive code paths. Single responsibility: define the seam.
- **Create** `lib/presentation/timer/rive_timer_view.dart` — `RiveTimerView` (StatefulWidget), `_RiveTimerViewState`, and the private `_DefaultRiveTimerController` impl that wraps a `rive.ViewModelInstance`. Single responsibility: translate `TimerState` + `Stream<TimerSideEffect>` into ViewModel property writes and trigger calls.
- **Create** `test/presentation/timer/rive_timer_view_test.dart` — three widget tests using a `_FakeController` that records calls.
- **Modify** `lib/core/rive_contract.dart` — replace the stale doc comment ("v1 uses Inputs. Migrating to Data Binding…") with the locked Data Binding language.

Domain, BLoC, and core constants are already in place from previous chunks; `TimerBloc` (landed on main via PR #30) already exposes `Stream<TimerSideEffect> sideEffects` in the shape this widget consumes.

---

## Chunk 1: RiveTimerController + RiveTimerView (Rive 0.14.6 + Data Binding)

### Task 1: Implement controller seam, widget, and widget tests

**Files:**
- Create: `lib/presentation/timer/rive_timer_controller.dart`
- Create: `lib/presentation/timer/rive_timer_view.dart`
- Create: `test/presentation/timer/rive_timer_view_test.dart`
- Modify: `lib/core/rive_contract.dart` (refresh stale doc comment)

The interface is API-version-independent; the widget's runtime path uses Rive 0.14.6's `RiveWidgetBuilder` with `dataBind: DataBind.auto()` and looks up properties on the bound `ViewModelInstance`. Tests use the `controllerFactory` seam and never touch Rive — they verify the state→property mapping and the side-effect → trigger forwarding.

- [ ] **Step 1a: Refresh the `rive_contract.dart` doc comment**

The constants are correct; only the leading doc comment is stale (it describes the rejected Inputs API). Replace lines 1–6 with:

```dart
/// String keys for the shared Rive Data Binding contract.
/// Every timer .riv asset must expose a state machine named [kStateMachineName]
/// and a default ViewModel marked **Exported** in the Rive editor whose
/// properties match the names below.
///
/// Constant *names* (`kInput*`, `kTrigger*`) are retained for diff continuity;
/// constant *values* are paths on the default ViewModel.
///
/// See docs/superpowers/specs/2026-05-04-visual-timer-design.md
/// §"Rive state-machine contract".
```

The constant declarations themselves do not change.

- [ ] **Step 1b: Create the controller interface**

`lib/presentation/timer/rive_timer_controller.dart`:
```dart
/// Test seam for [RiveTimerView]. The production implementation
/// (private to [RiveTimerView]) wraps a Rive [ViewModelInstance]; tests
/// pass a fake that records calls.
abstract interface class RiveTimerController {
  void setProgress(double value);
  void setOvertime(double value);
  void setPaused(bool value);
  void fireFinish();
  void fireReset();
}
```

- [ ] **Step 2: Write the failing widget tests**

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
        builder: (_, currentState, __) => RiveTimerView(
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
        builder: (_, currentState, __) => RiveTimerView(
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
}
```

- [ ] **Step 3: Run — expect failure (test does not yet have RiveTimerView)**

Run: `flutter test test/presentation/timer/rive_timer_view_test.dart`

Expected: FAIL with `Method not found: 'RiveTimerView'`.

- [ ] **Step 4: Implement `RiveTimerView` against Rive 0.14.6 with Data Binding**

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

/// Drives a Rive state machine from a [TimerState] and a
/// [Stream<TimerSideEffect>]. Owns no business logic — it is a thin adapter
/// between the domain types and the bound ViewModel's properties/triggers,
/// used identically by `TimerScreen` and `GalleryCard`.
///
/// Test seam: when [controllerFactory] is non-null, the widget bypasses the
/// real Rive widget tree (it cannot decode a real `.riv` in unit tests) and
/// drives the fake controller directly. Production callers leave it null;
/// the widget then loads the asset, auto-binds the default ViewModel, and
/// constructs a [_DefaultRiveTimerController] once the VMI is available.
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
  // Latch the most recent FinishReached arrival so it isn't lost while the
  // Rive file is still loading. Replayed once the controller is available.
  // Bool, not a counter: TimerEngine guarantees at most one FinishReached per run.
  bool _pendingFinish = false;
  // Tracks whether the current Idle visit has already fired its reset
  // trigger. Reset only fires on the Running→Idle transition (or on initial
  // Idle once the controller exists), not on every rebuild.
  bool _wasIdle = false;

  rive.FileLoader? _fileLoader; // null in test mode

  @override
  void initState() {
    super.initState();
    _sub = widget.sideEffects.listen(_onSideEffect);
    if (widget.controllerFactory != null) {
      _controller = widget.controllerFactory!();
      _apply();
    } else {
      _fileLoader = rive.FileLoader.fromAsset(
        widget.assetPath,
        riveFactory: rive.Factory.flutter,
      );
    }
  }

  @override
  void didUpdateWidget(covariant RiveTimerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sideEffects != widget.sideEffects) {
      _sub?.cancel();
      _sub = widget.sideEffects.listen(_onSideEffect);
    }
    if (oldWidget.assetPath != widget.assetPath &&
        widget.controllerFactory == null) {
      _fileLoader = rive.FileLoader.fromAsset(
        widget.assetPath,
        riveFactory: rive.Factory.flutter,
      );
      _controller = null;
      _wasIdle = false;
      // Drop any latched finish — it belonged to the previous asset.
      _pendingFinish = false;
    }
    _apply();
  }

  void _onSideEffect(TimerSideEffect effect) {
    final controller = _controller;
    switch (effect) {
      case FinishReached():
        if (controller == null) {
          // Rive file still loading — latch and replay on load.
          _pendingFinish = true;
        } else {
          controller.fireFinish();
        }
    }
  }

  void _apply() {
    final controller = _controller;
    if (controller == null) return;
    final state = widget.state;
    switch (state) {
      case Idle():
        controller.setProgress(0.0);
        controller.setOvertime(0.0);
        controller.setPaused(false);
        if (!_wasIdle) {
          controller.fireReset();
          _wasIdle = true;
        }
      case Running():
        controller.setProgress(state.progress);
        controller.setOvertime(state.overtimeSec.toDouble());
        controller.setPaused(state.isPaused);
        _wasIdle = false;
    }
    if (_pendingFinish) {
      _pendingFinish = false;
      controller.fireFinish();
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
      // Test mode — controller is wired in initState; render a placeholder.
      return const SizedBox.expand();
    }
    return rive.RiveWidgetBuilder(
      fileLoader: _fileLoader!,
      stateMachineSelector: const rive.StateMachineNamed(kStateMachineName),
      artboardSelector: widget.artboard != null
          ? rive.ArtboardNamed(widget.artboard!)
          : const rive.ArtboardDefault(),
      dataBind: rive.DataBind.auto(),
      onLoaded: _onLoaded,
      builder: (context, state) => switch (state) {
        rive.RiveLoaded(:final controller) =>
          rive.RiveWidget(controller: controller),
        rive.RiveLoading() => const SizedBox.expand(),
        rive.RiveFailed() => const SizedBox.expand(),
      },
    );
  }

  void _onLoaded(rive.RiveLoaded loaded) {
    // viewModelInstance is non-null when dataBind is supplied to the builder;
    // RiveWidgetBuilder threw RiveDataBindException on load if not.
    _controller = _DefaultRiveTimerController(loaded.viewModelInstance!);
    // Replay current state into the freshly-bound properties.
    // Note on ordering: if the latched state is Idle and a finish was
    // latched during async load, _apply() fires `reset` first (initial Idle
    // visit), then replays `finish`. The state machine briefly visits
    // prestart_idle before finish — acceptable for v1.
    _apply();
  }
}

/// Production [RiveTimerController]. Looks up the named properties once per
/// VMI binding; no-ops if a name is missing (which would indicate a `.riv`
/// whose default ViewModel doesn't conform to the contract — caught at
/// runtime by Chunk 8 integration tests, not unit tests).
class _DefaultRiveTimerController implements RiveTimerController {
  _DefaultRiveTimerController(rive.ViewModelInstance vmi)
      : _progress = vmi.number(kInputProgress),
        _overtime = vmi.number(kInputOvertime),
        _paused = vmi.boolean(kInputPaused),
        _finish = vmi.trigger(kTriggerFinish),
        _reset = vmi.trigger(kTriggerReset);

  final rive.ViewModelInstanceNumber? _progress;
  final rive.ViewModelInstanceNumber? _overtime;
  final rive.ViewModelInstanceBoolean? _paused;
  final rive.ViewModelInstanceTrigger? _finish;
  final rive.ViewModelInstanceTrigger? _reset;

  @override
  void setProgress(double value) {
    final progress = _progress;
    if (progress != null) progress.value = value;
  }

  @override
  void setOvertime(double value) {
    final overtime = _overtime;
    if (overtime != null) overtime.value = value;
  }

  @override
  void setPaused(bool value) {
    final paused = _paused;
    if (paused != null) paused.value = value;
  }

  @override
  void fireFinish() => _finish?.trigger();

  @override
  void fireReset() => _reset?.trigger();
}
```

Notes for the implementer:
- Do not hardcode `'Timer'`, `'progress'`, etc. Use the constants from `lib/core/rive_contract.dart` (already in place). The constant *names* (e.g. `kInputProgress`) are intentionally retained from the legacy spec for diff continuity; the *values* are now property paths on the default ViewModel.
- The interface method names `fireFinish` / `fireReset` stay (they describe semantics, not the underlying call); their implementations call `ViewModelInstanceTrigger.trigger()`. Do not rename to `triggerFinish` — that breaks the test file.
- We use `dataBind: DataBind.auto()`, which calls `file.createDefaultViewModelInstance(artboard)`. This requires the default VM to be marked **Exported** in the Rive editor — see the spec's "Editor requirement" callout in §"Rive state-machine contract".
- `Factory.flutter` is the right default: it's smaller and doesn't require `await RiveNative.init()` in `main()`. `Factory.rive` is the higher-fidelity native renderer; if a future task wants it, it must call `await RiveNative.init()` before `runApp`.
- `_pendingFinish` matters because `RiveWidgetBuilder` loads the file asynchronously; if `FinishReached` arrives before `_onLoaded`, dropping it would silently break the contract. **No v1 test exercises this path:** Chunk 8's integration test passes a `_NoopRiveController` via `controllerFactory`, which short-circuits `build()` before `RiveWidgetBuilder` is ever constructed; Chunk 7 ships zero-byte placeholder `.riv` files, so a real load would fail anyway. The latch is defensive code for when real assets replace placeholders post-v1 — flag for re-validation at that point. Do not add a brittle widget test that fakes file loading.
- The `RiveFailed` branch shows a blank box. That's intentional for v1: integration tests exercise the runtime path and will catch a missing/broken `.riv` (e.g., missing exported default VM). Wiring an error UI is outside the scope of this task.

- [ ] **Step 5: Run — expect pass**

Run: `flutter test test/presentation/timer/rive_timer_view_test.dart`

Expected: All three tests pass.

- [ ] **Step 6: Run the full suite to verify no regressions**

Run: `flutter test`

Expected: All tests passing (current baseline 45 + 3 new = 48 on this branch).

- [ ] **Step 7: Verify lints are clean**

Run: `flutter analyze`

Expected: `No issues found!`. The Data Binding API (`ViewModelInstance.number/boolean/trigger`) is the non-deprecated path, so there should be no deprecation warnings to suppress.

- [ ] **Step 8: Commit**

```bash
git add lib/core/rive_contract.dart \
        lib/presentation/timer/rive_timer_controller.dart \
        lib/presentation/timer/rive_timer_view.dart \
        test/presentation/timer/rive_timer_view_test.dart
git commit -m "Add RiveTimerView with injectable controller seam (Rive 0.14.6 + Data Binding)"
```

---

## Out of scope (intentional, do not add to this plan)

- Wiring `RiveTimerView` into `TimerScreen` or `GalleryCard` — that's Chunks 5 & 6 in the v1 plan.
- Adding real `.riv` assets — Chunk 7 ships placeholders.
- `await RiveNative.init()` in `main.dart` — only needed for `Factory.rive`; we use `Factory.flutter`.
- ~~Migrating to Rive Data Binding (View Models).~~ Done in this plan; closes tripleli/VisualTimers#15.
- Error UI for `RiveFailed`. Caught by Chunk 8 integration tests; v1 ships a blank box.

## Verification at the end of this plan

- [ ] `flutter test` passes (existing 45 + 3 new RiveTimerView tests = 48).
- [ ] `flutter analyze` is clean.
- [ ] One commit on the branch with the three new files plus the `lib/core/rive_contract.dart` doc-comment refresh.
- [ ] Updates to `docs/superpowers/plans/2026-05-05-visual-timer-v1.md` are NOT required — that document still describes the design intent correctly; only the API names in its Task 13 code blocks are stale, and this plan supersedes them.
