sealed class TimerState {
  const TimerState();
}

class Idle extends TimerState {
  const Idle(this.durationSec);

  /// Armed duration: how long the timer will run once `Started`. Also drives
  /// the idle-state readout and which duration chip is highlighted, and is
  /// the value `ResetRequested` returns to.
  final int durationSec;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Idle && other.durationSec == durationSec;
  @override
  int get hashCode => durationSec.hashCode;
}

class Running extends TimerState {
  const Running({
    required this.startedAt,
    required this.durationSec,
    required this.elapsedMs,
    required this.finishFired,
    required this.isPaused,
    this.pausedElapsedMs,
  });

  final DateTime startedAt;
  final int durationSec;
  final int elapsedMs;
  final bool finishFired;
  final bool isPaused;
  final int? pausedElapsedMs;

  int get remainingMs => durationSec * 1000 - elapsedMs;
  int get overtimeSec => remainingMs >= 0 ? 0 : (-remainingMs) ~/ 1000;
  double get progress => (elapsedMs / (durationSec * 1000)).clamp(0.0, 1.0);

  Running copyWith({
    int? elapsedMs,
    bool? finishFired,
    bool? isPaused,
    int? pausedElapsedMs,
    bool clearPausedElapsed = false,
  }) =>
      Running(
        startedAt: startedAt,
        durationSec: durationSec,
        elapsedMs: elapsedMs ?? this.elapsedMs,
        finishFired: finishFired ?? this.finishFired,
        isPaused: isPaused ?? this.isPaused,
        pausedElapsedMs: clearPausedElapsed ? null : (pausedElapsedMs ?? this.pausedElapsedMs),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Running &&
          other.startedAt == startedAt &&
          other.durationSec == durationSec &&
          other.elapsedMs == elapsedMs &&
          other.finishFired == finishFired &&
          other.isPaused == isPaused &&
          other.pausedElapsedMs == pausedElapsedMs;
  @override
  int get hashCode =>
      Object.hash(startedAt, durationSec, elapsedMs, finishFired, isPaused, pausedElapsedMs);
}
