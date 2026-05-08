import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/bundled_timer_catalog_repository.dart';
import 'data/repositories/shared_prefs_settings_repository.dart';
import 'data/services/audioplayers_audio_service.dart';
import 'data/system_wall_clock.dart';
import 'presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(VisualTimerApp(
    clock: const SystemWallClock(),
    settings: SharedPrefsSettingsRepository(prefs),
    catalog: const BundledTimerCatalogRepository(),
    audio: AudioPlayersAudioService(),
  ));
}
