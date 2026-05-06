import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/settings_repository.dart';
import '../../domain/settings/settings_defaults.dart';

class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  static const _kLastDuration = 'lastDurationSec';
  static const _kSoundEnabled = 'soundEnabled';

  final SharedPreferences _prefs;

  @override
  int get lastDurationSec =>
      _prefs.getInt(_kLastDuration) ?? kDefaultDurationSec;

  @override
  Future<void> setLastDurationSec(int value) =>
      _prefs.setInt(_kLastDuration, value);

  @override
  bool get soundEnabled =>
      _prefs.getBool(_kSoundEnabled) ?? kDefaultSoundEnabled;

  @override
  Future<void> setSoundEnabled(bool value) =>
      _prefs.setBool(_kSoundEnabled, value);
}
