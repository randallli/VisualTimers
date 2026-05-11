/// String keys for the shared Rive Data Binding contract.
/// Every timer .riv asset must expose a state machine named [kStateMachineName]
/// and a default ViewModel marked **Exported** in the Rive editor whose
/// Properties (Number / Boolean) and Triggers match the names below.
///
/// Constant values are member names on the default ViewModel — NOT State
/// Machine Inputs (which are deprecated in the Rive editor). The Flutter
/// runtime resolves these via `DataBind.auto()` in `RiveTimerView`.
///
/// See docs/superpowers/specs/2026-05-04-visual-timer-design.md
/// §"Rive state-machine contract" and assets/rive/README.md.
const kStateMachineName = 'OverTimer';
const kVmPropertyProgress = 'progress';
const kVmPropertyOvertime = 'overtime';
const kVmPropertyPaused = 'paused';
const kVmTriggerFinish = 'finish';
const kVmTriggerReset = 'reset';
