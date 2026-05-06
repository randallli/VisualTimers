import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visual_timer/data/repositories/shared_prefs_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPrefsSettingsRepository> build([
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
  }

  test('defaults: lastDurationSec=300, soundEnabled=true', () async {
    final repo = await build();
    expect(repo.lastDurationSec, 300);
    expect(repo.soundEnabled, isTrue);
  });

  test('setLastDurationSec persists and is readable', () async {
    final repo = await build();
    await repo.setLastDurationSec(600);
    expect(repo.lastDurationSec, 600);
  });

  test('setSoundEnabled persists and is readable', () async {
    final repo = await build();
    await repo.setSoundEnabled(false);
    expect(repo.soundEnabled, isFalse);
  });

  test('reads pre-existing values from storage', () async {
    final repo = await build({'lastDurationSec': 900, 'soundEnabled': false});
    expect(repo.lastDurationSec, 900);
    expect(repo.soundEnabled, isFalse);
  });
}
