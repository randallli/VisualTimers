abstract interface class SettingsRepository {
  int get lastDurationSec;
  Future<void> setLastDurationSec(int value);
  bool get soundEnabled;
  Future<void> setSoundEnabled(bool value);
}
