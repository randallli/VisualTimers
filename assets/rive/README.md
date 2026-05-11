# Authoring Contract-Compliant Rive Timers

This directory contains `.riv` files for the VisualTimer app. Each file must expose:
1. A **State Machine** named `OverTimer`.
2. A **default ViewModel** (marked Exported) with five Data Binding members: `progress`, `overtime`, `paused`, `finish`, `reset`.

The Flutter runtime drives the animation via **Data Binding** (not the deprecated State Machine Inputs API). Contract constants live in `lib/core/rive_contract.dart`; design spec is at `docs/superpowers/specs/2026-05-04-visual-timer-design.md`.

## Quick Links

- **Rive Editor**: https://rive.app/editor
- **Contract Source**: `lib/core/rive_contract.dart`
- **Design Spec**: `docs/superpowers/specs/2026-05-04-visual-timer-design.md`
- **Consumer Code**: `lib/presentation/timer/rive_timer_view.dart`

## 1. Editor Setup

1. Visit https://rive.app/editor and sign in (free account required).
2. Target runtime version: **`rive: ^0.14.6`** (ensure your animations export as compatible `.riv` files).
3. Create a new document for your timer.

## 2. Artboard & State Machine

1. Create an **Artboard** (or use the default one).
2. Toggle the editor into **Animate** mode (top-right of the editor — switches from Design to Animate).
3. In the bottom-left **Animations** panel, click the **`+`** button at the top of that panel, then choose **State Machine** from the dropdown.
4. Double-click the new entry in the Animations panel and rename it to exactly `OverTimer` — this name is hardcoded in `lib/core/rive_contract.dart` as `kStateMachineName`.

> Rive's editor UI shifts occasionally. If the steps above don't match what you see, check https://rive.app/community/doc/state-machine/docvfeP9OB80.

## 3. ViewModel, Properties & Triggers (Data Binding — NOT Inputs)

> **Important:** Rive's classic **State Machine Inputs** API is deprecated. The editor will show a deprecation warning if you use the Inputs panel. We use the newer **Data Binding** system instead — a ViewModel exposes Properties (Number / Boolean) and Triggers, and the Flutter runtime reads/writes them via `DataBind.auto()`. The five names below are **ViewModel members**, not State Machine Inputs. Do not add anything to the Inputs panel.

### 3a. Create the ViewModel

1. Open the **Data Bind** panel (look for the data-binding tab in the editor — usually adjacent to Assets / Inspector).
2. Create a new **ViewModel** (or use the auto-created default one).
3. **Mark the ViewModel as Exported.** This is required for `DataBind.auto()` in `RiveTimerView` to resolve it at load time. If you skip this, you will get `RiveDataBindException` at runtime.

### 3b. Add the five required members

Add the following Properties and Triggers to the ViewModel. Names must match **verbatim** — these are defined as string constants in `lib/core/rive_contract.dart`.

| Member Name | Kind | Type | Range / Notes | Constant |
|-------------|------|------|---------------|----------|
| `progress` | Property | Number | 0.0 to 1.0 (fraction of duration elapsed) | `kVmPropertyProgress` |
| `overtime` | Property | Number | ≥ 0 (seconds past zero) | `kVmPropertyOvertime` |
| `paused` | Property | Boolean | true when timer is paused, false when running | `kVmPropertyPaused` |
| `finish` | Trigger | — | fires once when timer hits zero | `kVmTriggerFinish` |
| `reset` | Trigger | — | fires when timer returns to idle/initial state | `kVmTriggerReset` |

**Typos will cause silent runtime no-ops** (see issue #49) — if `progress` is misspelled in the ViewModel, the timer will run but the animation won't update. Copy names directly from the Constant column.

## 4. Bind the ViewModel to the State Machine

The ViewModel members above are what your animation reads from. To make the state machine respond to them:

1. With the state machine selected, open the **Data Bind** / **Inspector** panel for state transitions.
2. **Bind Conditions** on transitions to ViewModel Properties — e.g. a transition fires when `progress >= 1` or `overtime > 0`.
3. **Bind Listeners / Events** to Triggers — e.g. an event plays the finish animation when `finish` is triggered.
4. **Bind shape properties** (color, opacity, position, scale) to ViewModel Properties — e.g. a fill rectangle's width = `progress * artboardWidth`.

Rive's auto-binding will map ViewModel members to state-machine inputs if the names match, but with the Inputs API deprecated, prefer driving state transitions and shape properties **directly** from the ViewModel via Data Bind expressions.

## 5. Wiring Animation Behavior

Design your animation to respond to the ViewModel members. Guidelines for v1:

- **`progress` (0–1)**: Drive a fill animation, clip path, or progress bar that animates from empty to full. Example: animate a rectangle's width or a shape's clip percentage proportionally.
- **`overtime` (≥ 0)**: Switch a visual state when `overtime > 0` (e.g., change a shape's color to red, dim the background, switch to a "warning" layer). Example: use a **State Condition** `overtime > 0.5` to trigger a state transition.
- **`paused` (boolean)**: Optionally freeze animations or dim the UI when `paused == true`.
- **`finish` (trigger)**: Play a one-shot animation when triggered (e.g., a burst, pulse, or highlight). This should fire once and not loop.
- **`reset` (trigger)**: Return to the initial/idle state (all shapes reset to their start values, animations clear).

## 6. Export Settings

1. File → Export as `.riv`
2. **Select "Runtime" format** (not "Source").
3. **Disable** any compression or optimization options that might break parsing on `rive ^0.14.6` (the app's current target).
4. Save the file as one of:
   - `assets/rive/sand.riv`
   - `assets/rive/candle.riv`
   - `assets/rive/orbit.riv`

## 7. Adding a New Timer End-to-End

Once your `.riv` is authored and exported:

1. **Drop the file** in `assets/rive/` (e.g., `assets/rive/my_timer.riv`).
2. **Add a row** to `lib/data/repositories/bundled_timer_catalog_repository.dart`:
   ```dart
   TimerSpec(
     id: 'my_timer',
     name: 'My Timer',
     rivAssetPath: 'assets/rive/my_timer.riv',
   ),
   ```
3. **No Dart code is needed** — the app will automatically load and bind the ViewModel. Per the spec, adding a timer is **content-only**.

## 8. Smoke Test

Verify your timer works locally:

1. Run the app: `flutter run`
2. Navigate to the gallery screen.
3. Find your timer in the gallery (it should appear as a card with a preview).
4. **Test the preview animation** (auto-cycles through `progress` 0→1→0).
5. **Tap the card** to open the full `TimerScreen`.
6. **Tap "Start"** and confirm:
   - The `progress` animation fills from 0→1 as time advances.
   - When the timer hits zero, `finish` fires (the finish animation plays, if you wired one).
   - After zero, `overtime` increases (visible as a color shift or visual change if you wired it).
7. **Tap "Pause"** and confirm the animation pauses.
8. **Tap "Reset"** and confirm the animation returns to the idle state.

If any of these steps fail, return to the editor and:
- Verify the state machine name is exactly `OverTimer`.
- Verify all five **ViewModel members** (Properties + Triggers) exist with the exact names from §3b.
- Verify the default ViewModel is marked **Exported**.
- Confirm state transitions and shape properties are bound to ViewModel members via Data Bind — not via the deprecated Inputs panel.

## Troubleshooting

**"RiveDataBindException: Could not find a ViewModel instance named..."**
- The default ViewModel is not marked **Exported** in the editor. Go back and export it.

**"Could not find property / trigger `<name>` on the ViewModel"**
- ViewModel member names do not match. Double-check against `lib/core/rive_contract.dart` — copy/paste to avoid typos.

**Timer screen renders but animation never updates**
- You likely authored the names in the **Inputs** panel (deprecated) instead of as **ViewModel Properties / Triggers**. The Flutter runtime reads Data Binding members, not State Machine Inputs. Move them to the ViewModel (see §3).

**State machine doesn't exist or isn't named "OverTimer"**
- The state machine name must be exactly `OverTimer` (case-sensitive). Rename it in the editor.

**File doesn't parse or app crashes on load**
- Ensure you exported as **Runtime** (not Source) format.
- Check the `rive` package version in `pubspec.yaml` — the app targets `^0.14.6`.

## References

- **VisualTimer Spec**: `docs/superpowers/specs/2026-05-04-visual-timer-design.md`
- **Rive SDK Docs**: https://help.rive.app/
- **Contract Constants**: `lib/core/rive_contract.dart`
- **Existing Example**: Check the git history or other `.riv` files in this directory for examples.
