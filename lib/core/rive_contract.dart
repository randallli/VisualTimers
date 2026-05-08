/// String keys for the shared Rive Data Binding contract.
/// Every timer .riv asset must expose a state machine named [kStateMachineName]
/// and a default ViewModel marked **Exported** in the Rive editor whose
/// properties match the names below.
///
/// Constant values are property paths on the default ViewModel.
///
/// See docs/superpowers/specs/2026-05-04-visual-timer-design.md
/// §"Rive state-machine contract".
const kStateMachineName = 'Timer';
const kVmPropertyProgress = 'progress';
const kVmPropertyOvertime = 'overtime';
const kVmPropertyPaused = 'paused';
const kVmTriggerFinish = 'finish';
const kVmTriggerReset = 'reset';
