sealed class TimerEvent {
  const TimerEvent();
}

class Started extends TimerEvent {
  const Started({required this.durationSec, required this.startedAt});
  final int durationSec;
  final DateTime startedAt;
}

class Paused extends TimerEvent {
  const Paused(this.at);
  final DateTime at;
}

class Resumed extends TimerEvent {
  const Resumed(this.at);
  final DateTime at;
}

class ResetRequested extends TimerEvent {
  const ResetRequested();
}

class Ticked extends TimerEvent {
  const Ticked(this.at);
  final DateTime at;
}

class AppResumed extends TimerEvent {
  const AppResumed(this.at);
  final DateTime at;
}

class DurationSelected extends TimerEvent {
  const DurationSelected(this.durationSec);
  final int durationSec;
}
