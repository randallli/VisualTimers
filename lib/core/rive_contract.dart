/// String keys for the shared Rive state-machine contract.
/// All timer .riv assets must expose a state machine matching these names.
/// See docs/superpowers/specs/2026-05-04-visual-timer-design.md §"Rive state-machine contract".
///
/// v1 uses Inputs. Migrating to Data Binding / View Models is tracked in
/// https://github.com/tripleli/VisualTimers/issues/15.
const kStateMachineName = 'Timer';
const kInputProgress = 'progress';
const kInputOvertime = 'overtime';
const kInputPaused = 'paused';
const kTriggerFinish = 'finish';
const kTriggerReset = 'reset';
