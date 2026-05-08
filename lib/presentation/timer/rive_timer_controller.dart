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
