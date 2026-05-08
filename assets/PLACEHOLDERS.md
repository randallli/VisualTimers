These asset files are zero-byte placeholders. Before shipping, replace with:
- assets/audio/finish.mp3 — short (<1.5s) finish tone
- assets/rive/{sand,candle,orbit}.riv — Rive files exposing the "Timer" state machine and a default ViewModel marked **Exported** (required by `DataBind.auto()`) per docs/superpowers/specs/2026-05-04-visual-timer-design.md

Tracked in https://github.com/tripleli/VisualTimers/issues/47, which also requires authoring `assets/rive/README.md` with editor instructions for the contract.
