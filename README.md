# VisualTimer

A Flutter app showcasing a curated set of visually distinct timers, each driven by a Rive animation conforming to one shared state-machine contract.

## Architecture

Three layers — `domain` (pure Dart, framework-free), `data` (concrete I/O), `presentation` (Flutter + flutter_bloc). See `docs/superpowers/specs/2026-05-04-visual-timer-design.md` for full design.

## Adding a new timer

1. Author a `.riv` file exposing a state machine named `Timer` per the contract in `lib/core/rive_contract.dart`.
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
