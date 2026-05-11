import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visual_timer/data/repositories/bundled_timer_catalog_repository.dart';
import 'package:visual_timer/data/repositories/shared_prefs_settings_repository.dart';
import 'package:visual_timer/data/system_wall_clock.dart';
import 'package:visual_timer/domain/services/audio_service.dart';
import 'package:visual_timer/presentation/app.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';

class _NoopAudio implements AudioService {
  @override
  Future<void> playFinishSound() async {}
}

class _NoopRiveController implements RiveTimerController {
  @override
  void setProgress(double value) {}
  @override
  void setOvertime(double value) {}
  @override
  void setPaused(bool value) {}
  @override
  void fireFinish() {}
  @override
  void fireReset() {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('gallery → timer screen → start', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(VisualTimerApp(
      clock: const SystemWallClock(),
      settings: SharedPrefsSettingsRepository(prefs),
      catalog: const BundledTimerCatalogRepository(),
      audio: _NoopAudio(),
      controllerFactory: _NoopRiveController.new,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Sand'), findsOneWidget);
    await tester.tap(find.text('Sand'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Start'), findsOneWidget);
  });
}
