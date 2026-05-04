# VisualTimer — v1 Product & Design Spec

**Date:** 2026-05-04
**Status:** Draft for implementation planning

## Summary

VisualTimer is a Flutter app whose value is a **gallery of distinct, beautifully animated visual timers**. The catalog itself is the experience; each timer is intentionally minimal as a feature surface. v1 ships a small bundled set (3–6 timers) with a single shared Rive state-machine contract, so adding a new timer is a pure content task.

## Goals

1. Showcase a curated set of visually distinct timers, each driven by a Rive animation conforming to one shared state-machine contract.
2. Make adding a new timer a content-only task: drop in a `.riv` file built to the contract, register one `TimerSpec` entry — no per-timer Dart code.
3. Build the timer engine (`TimerBloc`) so it already supports multiple concurrent instances, even though v1 only ever runs one.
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
- `rive` for animations, driven via state machine inputs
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

### Layout

```
lib/
├── main.dart
├── app.dart                      # MaterialApp + router
├── core/
│   ├── wall_clock.dart           # Injectable clock; the only DateTime.now() reader
│   └── rive_contract.dart        # Constants: state machine name, input names
├── data/
│   ├── timer_catalog.dart        # const list of TimerSpec
│   └── prefs_repository.dart     # shared_preferences wrapper
├── features/
│   ├── gallery/
│   │   ├── view/
│   │   │   ├── gallery_screen.dart
│   │   │   └── gallery_card.dart
│   │   └── cubit/
│   │       └── gallery_rotation_cubit.dart
│   ├── timer/
│   │   ├── bloc/
│   │   │   ├── timer_bloc.dart
│   │   │   ├── timer_event.dart
│   │   │   └── timer_state.dart
│   │   └── view/
│   │       ├── timer_screen.dart
│   │       ├── duration_chips.dart
│   │       └── rive_timer_view.dart
│   └── settings/
│       └── view/settings_screen.dart
└── audio/
    └── finish_sound.dart
```

### Key seams

- **`RiveTimerView`** — the only widget that knows the Rive state-machine input contract. Takes a `TimerState` and a `.riv` asset; sets `progress` and `overtime`, fires `finish` and `reset` triggers. Used identically by `TimerScreen` (real run) and `GalleryCard` (preview cycle). This widget *is* the contract from the Flutter side.
- **`TimerBloc`** — pure state machine. Consumes events and an injected ticker stream (default: `Stream.periodic(Duration(milliseconds: 33))` mapped through `WallClock`); emits states. Does not read `DateTime.now()` directly — receives times via events. Multi-instance safe by construction. Also exposes a `Stream<TimerSideEffect>` for one-shot events like `FinishReached`.
- **`WallClock`** — single point where wall-clock time is read. Injected; faked in tests.
- **`GalleryRotationCubit`** — owns "which visible card index is currently playing". Decoupled from `TimerBloc`. Gallery previews never touch the real timer Bloc.
- **`PrefsRepository`** — single seam for persisted settings. `lastDurationSec`, `soundEnabled`.
- **`FinishSound`** — plays the finish asset once on demand. Caller checks `soundEnabled` before invoking.

### Bloc scoping (Approach 2: per-timer Bloc)

A fresh `TimerBloc` is created in the timer route's `BlocProvider` and disposed when leaving the route. The Bloc class itself is multi-instance safe — a future "multi-timer dashboard" becomes a list of long-lived `TimerBloc` instances in a registry, no rewrite required.

## Rive state-machine contract

All `.riv` files in the catalog **must** expose a state machine named `"Timer"` whose internal states and inputs conform to this template. The template is the load-bearing interface — every timer is authored to it; Flutter code drives it; tests verify it.

### Required named states (inside the .riv file)

| State           | Purpose                                                                                       |
|-----------------|-----------------------------------------------------------------------------------------------|
| `prestart_idle` | Default entry state. Looping idle animation shown before the user starts the timer.          |
| `countdown`     | Active countdown. The `progress` input drives the visible animation 0.0 → 1.0.               |
| `pause_idle`    | Looping pause animation, distinct from `prestart_idle`. Entered when `paused` becomes true.  |
| `finish`        | Entered exactly once when the `finish` trigger fires. Plays the finish animation.            |
| `overtime`      | Optional. Open-ended post-finish animation, driven by the `overtime` input. Authors who do not want overrun behavior may omit this state and let the state machine dwell in `finish` until `reset`. |

### Required transitions

- `prestart_idle → countdown` when `progress` rises above 0.0
- `countdown → pause_idle` when `paused` becomes true
- `pause_idle → countdown` when `paused` becomes false
- `countdown → finish` on `finish` trigger
- `finish → overtime` automatically on finish-anim completion (or driven by `overtime` rising above 0)
- Any state `→ prestart_idle` on `reset` trigger

### Inputs

| Input      | Type    | Meaning                                                                                            |
|------------|---------|----------------------------------------------------------------------------------------------------|
| `progress` | Number  | 0.0 → 1.0 during countdown; clamps at 1.0 after finish.                                            |
| `overtime` | Number  | Seconds since `finish` fired (0 before). Drives the open-ended post-finish animation if present.   |
| `paused`   | Boolean | `true` while paused, `false` otherwise. Drives `countdown ↔ pause_idle` transitions.                |
| `finish`   | Trigger | Fired exactly once at the zero crossing.                                                           |
| `reset`    | Trigger | Returns the state machine to `prestart_idle`.                                                      |

Constants live in `lib/core/rive_contract.dart`:

```dart
const kStateMachineName = 'Timer';
const kInputProgress    = 'progress';
const kInputOvertime    = 'overtime';
const kInputPaused      = 'paused';
const kTriggerFinish    = 'finish';
const kTriggerReset     = 'reset';
```

## Data model

### Static catalog

```dart
class TimerSpec {
  final String id;
  final String name;
  final String rivAssetPath;
  final String? artboard;
}
const kTimerCatalog = <TimerSpec>[ /* 3-6 entries */ ];
```

### Persisted (shared_preferences)

| Key               | Type | Default | Notes                          |
|-------------------|------|---------|--------------------------------|
| `lastDurationSec` | int  | 300     | Global last-used preset value  |
| `soundEnabled`    | bool | true    | Plays finish sound when true   |

### Preset durations (constant)

`[60, 180, 300, 600, 900, 1800]` seconds → `1m · 3m · 5m · 10m · 15m · 30m`.

### `TimerEvent` (sealed)

- `Started(durationSec, startedAt)`
- `Paused(at)`
- `Resumed(at)`
- `Reset`
- `Ticked(now)` — emitted ~33ms by injected ticker while running
- `AppResumed(now)` — single event from `AppLifecycleState.resumed`

### `TimerState` (sealed)

- `Idle(durationSec)`
- `Running(startedAt, durationSec, isPaused, pausedRemaining?)` — covers both pre-finish and overrun. Derived: `remaining = durationSec - elapsed` (negative in overrun); `overtimeSec = max(0, -remaining)`.

`Finished` is **not** a terminal state. Crossing zero is a one-shot side-effect, not a state transition: the Bloc carries a `bool finishFired` flag inside `Running` and exposes a side-effect stream (`Stream<TimerSideEffect>`) emitting `FinishReached` exactly once. Listeners (`RiveTimerView`, `FinishSound`) react to that event. The state stream itself continues emitting `Running` with negative remaining.

## Background behavior

- Wall-clock based: no background isolate, no scheduled notifications.
- On `AppLifecycleState.resumed`, the route subscribed to `TimerBloc` adds an `AppResumed(WallClock.now)` event. The Bloc recomputes elapsed from `startedAt` and emits the up-to-date `Running` state. `RiveTimerView` reacts: sets `progress`, sets `overtime`, fires `finish` if the zero crossing is now in the past and hasn't already fired.

## Audio

- Single asset: `assets/audio/finish.mp3` — short tone (<1.5s).
- Played once by `FinishSound` when the foreground zero crossing occurs and `soundEnabled` is true. No queueing; no playback on resume into already-overrun state.

## Testing strategy

| Layer                    | What is tested                                                                                | How                                                                          |
|--------------------------|-----------------------------------------------------------------------------------------------|------------------------------------------------------------------------------|
| `TimerBloc`              | All state transitions; pause math; zero-crossing emits exactly one `FinishReached`; `AppResumed` recomputes correctly | `bloc_test` with injected fake `WallClock` and synthetic ticker stream       |
| `WallClock`              | Trivial wrapper                                                                               | covered transitively                                                         |
| `PrefsRepository`        | Read/write/defaults                                                                           | unit, `SharedPreferences.setMockInitialValues`                               |
| `GalleryRotationCubit`   | Cycles through visible indices, advances on completion, pauses when no cards visible          | unit                                                                         |
| `RiveTimerView`          | Maps `TimerState` → correct Rive inputs (number sets; trigger fired exactly once)             | widget test with a test-double `RiveAnimationController`                     |
| Gallery → Timer flow     | Tap card → timer screen → start → finish → back to gallery                                    | integration test using a dummy `.riv` asset                                  |
| Multi-timer-readiness    | Two `TimerBloc` instances run independently with no shared state bleed                        | unit test — validates the deliberate future direction                        |

## Success criteria

- Adding a new bundled timer requires zero Dart code beyond a `TimerSpec` entry and a `.riv` asset registered in `pubspec.yaml`.
- App backgrounded mid-countdown and returned shows correct remaining/overrun time within ~100ms of wall clock.
- `TimerBloc` passes the multi-instance independence test without modification.
- Foreground zero crossing fires exactly one `finish` Rive trigger and at most one finish sound.

## Deliberate future hooks

- `TimerBloc` shape already supports N concurrent instances → multi-timer dashboard later requires no rewrite of timer logic.
- Rive contract `overtime` input → authors can ship open-ended timers (e.g., melting candle) that keep evolving past zero.
- `PrefsRepository` is the seam for adding future settings (haptics, theme override, default duration) without schema thrash.

## Open questions

None at this point. Implementation planning can proceed.
