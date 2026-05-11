# VisualTimer — v1 Product & Design Spec

**Date:** 2026-05-04
**Status:** Draft for implementation planning

## Summary

VisualTimer is a Flutter app whose value is a **gallery of distinct, beautifully animated visual timers**. The catalog itself is the experience; each timer is intentionally minimal as a feature surface. v1 ships a small bundled set (3–6 timers) with a single shared Rive state-machine contract, so adding a new timer is a pure content task.

## Goals

1. Showcase a curated set of visually distinct timers, each driven by a Rive animation conforming to one shared state-machine contract.
2. Make adding a new timer a content-only task: drop in a `.riv` file built to the contract, register one `TimerSpec` entry — no per-timer Dart code.
3. Keep timer business logic (the state machine in `TimerEngine`) free of `flutter_bloc` and `package:flutter` so it is reusable across multiple concurrent instances and across non-Bloc adapters in the future, even though v1 only ever runs one timer at a time.
4. Resume the app after backgrounding with the correct remaining time (within ~100ms of wall clock).

## Non-goals (v1)

- Multiple concurrent active timers
- Custom durations (only presets)
- Haptics, local notifications, intervals/loops, named/saved timers
- Light/dark theming controls (follows system implicitly)
- Remote catalog or user-imported `.riv` files
- Run history, statistics, user accounts
- Localization beyond English

## Target user

A general user who appreciates well-crafted visual experiences and wants a calm, attractive timer for everyday use. The gallery itself — variety of styles — is the draw.

## Tech stack

- Flutter
- `flutter_bloc` for state management (one Bloc instance per active timer route)
- `rive` for animations, driven via Data Binding (default ViewModel properties)
- `shared_preferences` for persisted prefs
- Dart 3 sealed classes for `TimerState` / `TimerEvent`

## User flows

### Flow A — Run a timer (happy path)

1. App opens to **Gallery** (2-column grid). Visible cards rotate sequentially through their full Rive lifecycle (~8s each), top-to-bottom, left-to-right by visible position. Offscreen cards stay paused.
2. Tap a card → navigate to **Timer screen** for that timer's id.
3. Timer screen: full-size Rive in `idle`, preset chips `1m · 3m · 5m · 10m · 15m · 30m`, Start button. The chip matching the global last-used duration is preselected (default 5m on first launch).
4. Tap **Start** → Rive transitions to `countdown`; `progress` input drives 0→1 over the duration; remaining time shown as `MM:SS`.
5. Reach zero → Rive `finish` trigger fires once → finish sound plays once (if enabled). Bloc continues running into overrun.
6. While in overrun, `overtime` input ramps in seconds-since-finish; UI shows `+MM:SS`. Reset/Done remain available.
7. Tap **Done** (or back) → return to gallery. Bloc disposed.

### Flow B — Pause / reset

- Pause holds Rive at current `progress`; resume continues from the same wall-clock-equivalent point.
- Reset returns to `idle` with the originally selected duration still chosen.

### Flow C — Background / resume

- App backgrounded mid-run → on `AppLifecycleState.resumed`, Bloc receives `AppResumed(now)` and recomputes elapsed from `startedAt` against wall clock. Rive `progress` and `overtime` are set to correct values.
- If the zero crossing occurred while backgrounded, the `finish` Rive trigger is fired on resume, but **no finish sound plays** (sound only triggers when zero crossing happens with the app foregrounded).

### Flow D — Settings

- Single screen, single toggle: "Sound on finish". Persisted.

### Gallery rotation behavior

- **All visible cards remain in `prestart_idle`** — their idle animation loops naturally; cards are never visually frozen.
- **Exactly one card at a time** runs the full preview cycle: `prestart_idle → countdown (compressed 0→1 over ~6s) → finish → overtime ramp (~2s) → reset → prestart_idle`. Total ~8s per card.
- Cards with no `overtime` state simply dwell briefly on `finish` before `reset`.
- A `GalleryRotationCubit` tracks the currently-previewing visible card. When the active card completes its cycle, the cubit advances to the next visible card.
- "Visible" = card has ≥50% viewport intersection (via `VisibilityDetector` or equivalent). Cards report visibility changes to the cubit, which maintains an ordered list of currently-visible indices (top-to-bottom, left-to-right).
- The currently-previewing card receives **no visual emphasis** — the animation alone is the signal.

## Architecture

This codebase follows the architecture and design principles in `CLAUDE.md`: Clean Architecture (deps point inward), SOLID, and composition over inheritance. Three layers — `domain`, `data`, `presentation` — plus a small `core` ring for framework-agnostic primitives.

### Layer dependency rule

```
presentation  ──▶  domain  ◀──  data
   (Flutter,           (pure              (shared_preferences,
    Bloc, Rive)        Dart, no            audioplayers, asset
                        deps)              loaders, network)
```

- `domain` has zero imports from `data` or `presentation`. It is plain Dart; no `package:flutter`, no `package:flutter_bloc`, no `package:shared_preferences`.
- `data` imports `domain` (to implement its interfaces). It owns concrete I/O.
- `presentation` imports `domain` (to call its types) and `data` only at the composition root (`main.dart` / `app.dart`) for wiring.
- `core` holds framework-agnostic primitives that are too small or too cross-cutting to belong to one layer (e.g., the `WallClock` interface, Rive contract constants).

### Layout

```
lib/
├── main.dart                                         # composition root
├── core/
│   ├── wall_clock.dart                               # abstract WallClock
│   └── rive_contract.dart                            # state-machine name + view-model property paths
├── domain/
│   ├── entities/
│   │   └── timer_spec.dart
│   ├── timer/
│   │   ├── timer_engine.dart                         # pure state-machine logic
│   │   ├── timer_state.dart                          # sealed
│   │   ├── timer_event.dart                          # sealed
│   │   └── timer_side_effect.dart                    # sealed
│   ├── repositories/
│   │   ├── settings_repository.dart                  # abstract
│   │   └── timer_catalog_repository.dart             # abstract
│   └── services/
│       └── audio_service.dart                        # abstract
├── data/
│   ├── system_wall_clock.dart                        # implements WallClock
│   ├── repositories/
│   │   ├── shared_prefs_settings_repository.dart     # implements SettingsRepository
│   │   └── bundled_timer_catalog_repository.dart     # implements TimerCatalogRepository
│   └── services/
│       └── audioplayers_audio_service.dart           # implements AudioService
└── presentation/
    ├── app.dart                                      # MaterialApp + routing
    ├── timer/
    │   ├── timer_bloc.dart                           # adapter over TimerEngine
    │   ├── timer_screen.dart
    │   ├── duration_chips.dart
    │   ├── rive_timer_view.dart
    │   └── rive_timer_controller.dart                # interface + DefaultRiveTimerController
    ├── gallery/
    │   ├── gallery_rotation_cubit.dart
    │   ├── gallery_rotation_state.dart
    │   ├── gallery_screen.dart
    │   └── gallery_card.dart
    └── settings/
        ├── settings_cubit.dart
        └── settings_screen.dart
```

### Key seams

#### Domain (pure Dart)

- **`TimerEngine`** — pure state machine. A plain Dart class with a single method `next(TimerState current, TimerEvent event) → TimerStep` where `TimerStep` carries the next `TimerState` plus any one-shot `TimerSideEffect`s emitted by this transition (e.g., `FinishReached`). No `DateTime.now()` reads; all times arrive on events. Zero framework dependencies. Independently unit-testable as plain functions over plain data.
- **`SettingsRepository`** *(abstract)* — `int get lastDurationSec`, `Future<void> setLastDurationSec(int)`, `bool get soundEnabled`, `Future<void> setSoundEnabled(bool)`. The interface; no storage knowledge.
- **`TimerCatalogRepository`** *(abstract)* — `List<TimerSpec> all()`. Returns the bundled v1 catalog; future remote-catalog implementations slot in here.
- **`AudioService`** *(abstract)* — `Future<void> playFinishSound()`. Production playback is one method.
- **`TimerSpec`** — domain entity (id, name, asset path, optional artboard).

#### Core (interfaces shared by every layer)

- **`WallClock`** *(abstract, in `core/`)* — `DateTime now()`. The single seam for wall-clock time. `core` rather than `domain` because it is referenced from all three layers (the engine takes one; the Bloc takes one; integration code injects one).
- **`RiveContract`** — string constants (state-machine name, view-model property paths). Pure data; no behavior.

#### Data (implementations)

- **`SystemWallClock`** — `DateTime.now()` reader.
- **`SharedPrefsSettingsRepository`** — implements `SettingsRepository` over `shared_preferences`.
- **`BundledTimerCatalogRepository`** — implements `TimerCatalogRepository`; returns the bundled `const` list of `TimerSpec`s.
- **`AudioPlayersAudioService`** — implements `AudioService` over `audioplayers`. Swallows playback errors.

#### Presentation (Flutter + Bloc)

- **`TimerBloc`** *(adapter over `TimerEngine`)* — `extends Bloc<TimerEvent, TimerState>` from `flutter_bloc`. Its `on<…>` handlers translate Bloc events into `engine.next(state, event)` calls, emit the returned next state, and forward returned side-effects onto a `Stream<TimerSideEffect>` (`sideEffects` getter). Owns the ticker `StreamSubscription`, the `WallClock` injection, and the side-effect controller — but no business logic. All correctness lives in `TimerEngine`.
- **`RiveTimerView`** — the only widget that knows the Rive contract. Takes a `TimerState`, a `.riv` asset path, and a `Stream<TimerSideEffect>`; sets `progress`, `overtime`, `paused` properties on the bound `ViewModelInstance`; fires `finish` and `reset` triggers. Backed by an injectable `RiveTimerController` interface (`DefaultRiveTimerController` for prod, fakes in tests). Used identically by `TimerScreen` (real run) and `GalleryCard` (preview cycle).
- **`GalleryRotationCubit`** — owns "which visible card is currently previewing". UI orchestration only; no business logic.
- **`SettingsCubit`** — exposes `soundEnabled`; calls `SettingsRepository`.

### Design notes on BLoC and SOLID trade-offs

- **Side-effects as a separate stream, not as state.** `FinishReached` is a one-shot event, not a durable fact about the timer. Modeling it as a `TimerState` variant would force every rebuild to re-decide whether the trigger had "already fired"; modeling it as a status flag would leak transient concerns into the state shape. We deliberately depart from the strict BLoC "state is the single source of truth" stance and expose a `Stream<TimerSideEffect>` from `TimerBloc`. Listeners (`RiveTimerView`, `TimerScreen`) consume it the same way they would consume a `BlocListener` — but the stream guarantees one-shot delivery without state-driven dedupe.
- **Sound gating lives in presentation, by rule.** `TimerEngine` emits `FinishReached` on every foreground zero crossing. `TimerScreen` decides whether to honor it by consulting `SettingsRepository.soundEnabled`. This keeps `TimerEngine` and `TimerBloc` free of any service dependency (no `AudioService`, no `SettingsRepository` in the engine). The trade-off: the "play sound when enabled" rule is presentation-layer policy, not domain logic. This is intentional — treat side-effect honoring as a presentation concern.
- **`SettingsRepository` is intentionally a grab-bag at v1.** It bundles `lastDurationSec` and `soundEnabled`, which strictly speaking violates ISP (`SettingsCubit` only needs the sound half; the timer screen only needs the duration half). At two keys this is over-engineering to split. The seam to split into focused interfaces (`DurationPreferences`, `SoundPreferences`, …) opens when a third preference appears.
- **Engine vocabulary is closed sealed hierarchies.** `TimerEvent`, `TimerState`, and `TimerSideEffect` are Dart 3 sealed classes. Adding a variant forces updates at every exhaustive switch — i.e., the engine vocabulary is closed for OCP-style plug-in extension. We accept this trade for compile-time exhaustiveness over the engine's small, stable surface. New behavior is added via new repositories/services (which *are* open for extension), not new event types.

### Bloc scoping (per-route Bloc)

A fresh `TimerBloc` is created in the timer route's `BlocProvider` and disposed when leaving the route. The Bloc class — and the `TimerEngine` it wraps — are multi-instance safe by construction; a future "multi-timer dashboard" becomes a list of long-lived `TimerBloc` instances in a registry, no rewrite required.

### Composition root

`main.dart` constructs the concrete dependencies and passes interfaces down:

```dart
final clock = SystemWallClock();
final settings = SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
final catalog = const BundledTimerCatalogRepository();
final audio = AudioPlayersAudioService();
runApp(VisualTimerApp(
  clock: clock,
  settings: settings,
  catalog: catalog,
  audio: audio,
));
```

`VisualTimerApp` and downstream widgets only reference the interfaces.

## Rive state-machine contract

All `.riv` files in the catalog **must** expose a state machine named `"OverTimer"` and a default ViewModel (marked **Exported** in the Rive editor) whose properties drive that state machine. The template is the load-bearing interface — every timer is authored to it; Flutter code drives it via Data Binding; tests verify it.

> **Editor requirement:** the default ViewModel must be marked **Exported** so `DataBind.auto()` can instantiate it at load time. A `.riv` lacking an exported default VM will throw `RiveDataBindException` — this is a hard authoring requirement, surfaced by the Chunk 8 integration tests.

> **API choice:** v1 uses Rive Data Binding (View Models). The deprecated state-machine Inputs API was rejected before any `.riv` files were authored, so there is no migration to perform. **Closes [#15](https://github.com/tripleli/VisualTimers/issues/15).**

### Required named states (inside the .riv file)

| State           | Purpose                                                                                       |
|-----------------|-----------------------------------------------------------------------------------------------|
| `prestart_idle` | Default entry state. Looping idle animation shown before the user starts the timer.          |
| `countdown`     | Active countdown. The `progress` property drives the visible animation 0.0 → 1.0.            |
| `pause_idle`    | Looping pause animation, distinct from `prestart_idle`. Entered when `paused` becomes true.  |
| `finish`        | Entered exactly once when the `finish` trigger fires. Plays the finish animation.            |
| `overtime`      | Optional. Open-ended post-finish animation, driven by the `overtime` property. Authors who do not want overrun behavior may omit this state and let the state machine dwell in `finish` until `reset`. |

### Required transitions

- `prestart_idle → countdown` when `progress` rises above 0.0
- `countdown → pause_idle` when `paused` becomes true
- `pause_idle → countdown` when `paused` becomes false
- `countdown → finish` on `finish` trigger
- `finish → overtime` automatically on finish-anim completion (or driven by `overtime` rising above 0)
- Any state `→ prestart_idle` on `reset` trigger

### View model properties

All five values live on the default ViewModel. State-machine listeners on each property drive the transitions above.

| Property   | Type    | Meaning                                                                                            |
|------------|---------|----------------------------------------------------------------------------------------------------|
| `progress` | Number  | 0.0 → 1.0 during countdown; clamps at 1.0 after finish.                                            |
| `overtime` | Number  | Seconds since `finish` fired (0 before). Drives the open-ended post-finish animation if present.   |
| `paused`   | Boolean | `true` while paused, `false` otherwise. Drives `countdown ↔ pause_idle` transitions.               |
| `finish`   | Trigger | Fired exactly once at the zero crossing (Flutter calls `.trigger()` on the property).              |
| `reset`    | Trigger | Returns the state machine to `prestart_idle`.                                                      |

Constants live in `lib/core/rive_contract.dart`. Constant *names* keep the `kInput*` / `kTrigger*` form for diff continuity; the *values* are the property paths on the default ViewModel:

```dart
const kStateMachineName = 'OverTimer';
const kInputProgress    = 'progress';
const kInputOvertime    = 'overtime';
const kInputPaused      = 'paused';
const kTriggerFinish    = 'finish';
const kTriggerReset     = 'reset';
```

## Data model

### Domain entity: `TimerSpec`

```dart
class TimerSpec {
  final String id;
  final String name;
  final String rivAssetPath;
  final String? artboard;
}
```

The bundled catalog is held by `BundledTimerCatalogRepository.all()` (returns `const <TimerSpec>[ /* 3-6 entries */ ]`). Consumers of the catalog depend on `TimerCatalogRepository`, never the const list directly.

### Persisted settings (via `SettingsRepository`)

| Key               | Type | Default | Notes                          |
|-------------------|------|---------|--------------------------------|
| `lastDurationSec` | int  | 300     | Global last-used preset value  |
| `soundEnabled`    | bool | true    | Plays finish sound when true   |

The `SharedPrefsSettingsRepository` implementation owns the storage keys and defaults. Higher layers see only the `int`/`bool` accessors.

### Preset durations (domain constant)

`[60, 180, 300, 600, 900, 1800]` seconds → `1m · 3m · 5m · 10m · 15m · 30m`. Lives in `domain/timer/`.

### `TimerEvent` (sealed, in `domain/timer/`)

- `Started(durationSec, startedAt)`
- `Paused(at)`
- `Resumed(at)`
- `Reset`
- `Ticked(now)` — emitted by the injected ticker while running
- `AppResumed(now)` — single event from `AppLifecycleState.resumed`
- `DurationSelected(durationSec)` — Idle-only

### `TimerState` (sealed, in `domain/timer/`)

- `Idle(durationSec)`
- `Running(startedAt, durationSec, elapsedMs, finishFired, isPaused, pausedElapsedMs?)` — covers both pre-finish and overrun. Derived getters: `remainingMs = durationSec * 1000 - elapsedMs` (negative in overrun); `overtimeSec = max(0, -remainingMs ~/ 1000)`; `progress = clamp(elapsedMs / (durationSec*1000), 0, 1)`.

`Finished` is **not** a state. Crossing zero is a one-shot **side-effect**: `TimerEngine.next(...)` returns a `TimerStep` carrying a `FinishReached` side-effect. The Bloc forwards that onto `Stream<TimerSideEffect>`. Listeners (`RiveTimerView`, the `AudioService` caller in `TimerScreen`) react to it. The state continues as `Running` with negative `remainingMs`.

### `TimerSideEffect` (sealed)

- `FinishReached`

### `TimerEngine` shape

```dart
class TimerStep {
  const TimerStep(this.next, this.sideEffects);
  final TimerState next;
  final List<TimerSideEffect> sideEffects;
}

abstract class TimerEngine {
  TimerStep next(TimerState current, TimerEvent event);
}
```

The default implementation `DefaultTimerEngine` is pure: same inputs always produce the same outputs. No fields, no clocks, no streams.

## Background behavior

- Wall-clock based: no background isolate, no scheduled notifications.
- On `AppLifecycleState.resumed`, the route subscribed to `TimerBloc` adds an `AppResumed(WallClock.now)` event. The Bloc recomputes elapsed from `startedAt` and emits the up-to-date `Running` state. `RiveTimerView` reacts: sets `progress`, sets `overtime`, fires `finish` if the zero crossing is now in the past and hasn't already fired.

## Audio

- Single asset: `assets/audio/finish.mp3` — short tone (<1.5s).
- `AudioService.playFinishSound()` is invoked by `TimerScreen` when it observes `FinishReached` on the side-effect stream **and** `SettingsRepository.soundEnabled` is true. No queueing; no playback on resume into already-overrun state.
- Production implementation `AudioPlayersAudioService` swallows playback errors — audio failures must never crash the app.

## Testing strategy

| Layer                              | What is tested                                                                                                            | How                                                                          |
|------------------------------------|---------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------|
| `TimerEngine` (domain)             | All transitions; pause math; zero-crossing produces exactly one `FinishReached`; `AppResumed` recomputes elapsed correctly | Pure Dart unit tests — no Bloc, no clock injection (times come in via events) |
| `TimerBloc` (presentation adapter) | Forwards events to engine; emits engine's next state; forwards side-effects on stream; manages ticker subscription         | `bloc_test` with stub `TimerEngine` and synthetic ticker stream              |
| `WallClock`                        | Trivial wrapper                                                                                                           | covered transitively                                                         |
| `SharedPrefsSettingsRepository`    | Read/write/defaults                                                                                                       | unit, `SharedPreferences.setMockInitialValues`                               |
| `BundledTimerCatalogRepository`    | Returns the bundled catalog                                                                                               | unit                                                                         |
| `AudioPlayersAudioService`         | Calls underlying player; swallows errors                                                                                  | unit with mock `AudioPlayer`                                                 |
| `GalleryRotationCubit`             | Cycles through visible indices, advances on completion, clears when no cards visible                                       | unit                                                                         |
| `RiveTimerView`                    | Maps `TimerState` → correct view-model properties (`progress`, `overtime`, `paused`); trigger fired exactly once on side-effect | widget test with a fake `RiveTimerController`                                |
| Gallery → Timer flow               | Tap card → timer screen → start → finish → back to gallery                                                                | integration test using a dummy `.riv` asset                                  |
| Multi-instance independence        | Two `TimerBloc` instances run independently with no shared state bleed (also: two `TimerEngine` callers stay independent)  | unit test — validates the deliberate future direction                        |

## Success criteria

- Adding a new bundled timer requires zero Dart code beyond a `TimerSpec` entry and a `.riv` asset registered in `pubspec.yaml`.
- App backgrounded mid-countdown and returned shows correct remaining/overrun time within ~100ms of wall clock.
- `TimerBloc` passes the multi-instance independence test without modification.
- Foreground zero crossing fires exactly one `finish` Rive trigger and at most one finish sound.

## Deliberate future hooks

- `TimerEngine` is pure and instance-free; `TimerBloc` is a thin adapter — multi-timer dashboard later requires no rewrite of timer logic.
- Rive contract `overtime` property → authors can ship open-ended timers (e.g., melting candle) that keep evolving past zero.
- `SettingsRepository` interface is the seam for adding future settings (haptics, theme override, default duration) without schema thrash.
- `TimerCatalogRepository` interface is the seam for replacing the bundled catalog with a remote / user-imported source later.
- `AudioService` interface is the seam for richer audio later (per-timer finish sounds, multi-track) without touching `TimerScreen`.

## Open questions

None at this point. Implementation planning can proceed.
