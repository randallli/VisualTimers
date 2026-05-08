# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Branching

- **Never settle onto `main`.** If the current branch is `main` (check with `git rev-parse --abbrev-ref HEAD`), create and check out a new working branch before making any changes.
- The new branch name is the basename of the current worktree directory (e.g. `shanghai` for `.../worktree/shanghai`).
- If a branch with that name already exists locally or on the remote, increment the trailing number (or append `2` if there is none): `shanghai` → `shanghai2` → `shanghai3`, etc. Use the first name that is unused both locally and on `origin`.

## Git & GitHub Tooling

- **Prefer MCP tools over shell commands** for GitHub operations. Use `mcp__github-tripleli__*` (or `mcp__plugin_github_github__*`) tools for issues, PRs, file fetches, branch creation, and commits/pushes via `push_files` whenever possible, instead of `gh` or `git` via Bash.
- Fall back to Bash `git`/`gh` only when no equivalent MCP tool exists (e.g. local rebase, worktree management, interactive operations).
- **Keep the PR description merge-ready on every push.** The title and body become the squash-merge commit message, and a squash-merge can fire from the web UI or another checkout at any time. After any diff change (commits, rebases, scope shifts), update the PR before reporting its URL.

## Project context

VisualTimer is a Flutter app: a gallery of visually distinct, Rive-animated timers. The v1 design spec is the source of truth — see `docs/superpowers/specs/2026-05-04-visual-timer-design.md`.

### Tech stack

- Flutter, Dart 3 (sealed classes for `TimerEvent` / `TimerState`)
- `flutter_bloc` — one `TimerBloc` per active timer route
- `rive` — animations driven via state machine inputs
- `shared_preferences` — persisted prefs (`lastDurationSec`, `soundEnabled`)

### Project layout (target — per spec, not yet on disk)

Implementation will live under `lib/` split by feature, with shared seams in `core/` and `data/`:

```
lib/
├── core/            # wall_clock.dart, rive_contract.dart
├── data/            # timer_catalog.dart, prefs_repository.dart
├── features/
│   ├── gallery/     # gallery_screen, gallery_card, gallery_rotation_cubit
│   ├── timer/       # timer_bloc + timer_screen, duration_chips, rive_timer_view
│   └── settings/
└── audio/           # finish_sound.dart
```

### Hard rules from the spec

- **Rive contract is fixed**: every `.riv` exposes a state machine named `Timer` with inputs `progress` (Number), `overtime` (Number), `finish` (Trigger), `reset` (Trigger). Constants live in `lib/core/rive_contract.dart` — refer to them, never hardcode the strings.
- **`RiveTimerView` is the only widget that touches Rive inputs.** Used identically by `TimerScreen` and `GalleryCard`.
- **`TimerBloc` is multi-instance safe.** Never introduce module-level/singleton state into it; v1 runs one instance but the multi-instance independence test must keep passing.
- **`WallClock` is the only place `DateTime.now()` is read.** `TimerBloc` receives times via events (`Started.startedAt`, `Ticked.now`, `AppResumed.now`) and never calls `DateTime.now()` directly. Tests inject a fake clock + synthetic ticker stream.
- **Adding a new timer is content-only**: a `TimerSpec` entry in `timer_catalog.dart` plus a `.riv` asset. No per-timer Dart.
- **Zero-crossing is a side-effect, not a state.** `Finished` is not a terminal state — `Running` continues with negative remaining; `FinishReached` is emitted exactly once on the side-effect stream. Finish sound only plays on foreground zero crossing.

### Testing

- `TimerBloc` → `bloc_test` with injected `WallClock` fake and synthetic ticker stream.
- `RiveTimerView` → widget test with a test-double `RiveAnimationController` that verifies number sets and that triggers fire exactly once.
- A multi-instance independence test for `TimerBloc` exists and must keep passing.

## Style guide

Follow Google's Flutter and Dart style guides for all code in this repo:

- **Effective Dart** (language idioms, naming, docs, usage): https://dart.dev/effective-dart
- **Flutter repo style guide** (Flutter-specific conventions, widget structure, ordering): https://github.com/flutter/flutter/blob/main/docs/contributing/Style-guide-for-Flutter-repo.md

Key points to apply by default:
- `lowerCamelCase` for members and locals, `UpperCamelCase` for types, `lowercase_with_underscores` for files and directories.
- **Prefer verbose, descriptive identifiers.** Names should read like prose — `remainingDuration`, `activeCardIndex`, `finishSoundPlayer` — not `rd`, `idx`, `fsp`. Optimize for the reader, not the typist.
- Avoid abbreviations and acronyms in names unless they are domain-standard and universally understood (e.g. `url`, `id`) or unit suffixes where the unit matters for correctness (`Sec`, `Ms`, `Px` — as in `lastDurationSec`). Spell out `repository`, `controller`, `configuration`, `duration` — never `repo`, `ctrl`, `cfg`, `dur`.
- Single-letter identifiers are reserved for a narrow set of conventions: loop counters (`i`, `j`) in trivial loops, coordinates (`x`, `y`, `dx`, `dy`) in geometry, `catch (e)`, and `_` for unused parameters. Anywhere else, use a descriptive name — even for short-lived locals and lambda parameters (`builder.map((spec) => …)`, not `builder.map((s) => …)`).
- Boolean names should read as predicates: `isRunning`, `hasFinished`, `shouldPlaySound` — not `running`, `finish`, `sound`.
- Prefer `final` over `var`; use `const` constructors and literals wherever possible.
- One class per file when practical; file name matches the primary class in `snake_case`.
- Order within a widget: constructor → fields → lifecycle methods → `build` → private helpers.
- Use trailing commas on multi-argument calls so `dart format` produces vertical layout.
- Run `dart format` and `flutter analyze` clean — no analyzer warnings or lints in committed code.
- Document public APIs with `///` doc comments; start with a single-sentence summary.

## Architecture & Design Principles

When writing or modifying code in this repository, adhere to the following principles:

### Clean Architecture
- Separate concerns into distinct layers (e.g., domain/entities, use cases, interface adapters, frameworks/drivers).
- Dependencies point inward: outer layers depend on inner layers, never the reverse.
- Keep business logic independent of frameworks, UI, and external services.
- Use dependency inversion at layer boundaries (depend on abstractions, not concretions).

### SOLID Principles
- **Single Responsibility**: Each class/module has one reason to change.
- **Open/Closed**: Open for extension, closed for modification — extend behavior without altering existing code.
- **Liskov Substitution**: Subtypes must be substitutable for their base types without breaking correctness.
- **Interface Segregation**: Prefer many small, focused interfaces over large general-purpose ones.
- **Dependency Inversion**: Depend on abstractions, not on concrete implementations.

### Composition Over Inheritance
- Prefer composing behavior from small, focused components over deep inheritance hierarchies.
- Use inheritance only for genuine "is-a" relationships with stable, well-defined contracts.
- Favor injecting collaborators (strategies, services, mixins/traits) over extending base classes to gain functionality.
