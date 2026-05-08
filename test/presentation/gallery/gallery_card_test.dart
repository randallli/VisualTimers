import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:visual_timer/domain/entities/timer_spec.dart';
import 'package:visual_timer/presentation/gallery/gallery_card.dart';
import 'package:visual_timer/presentation/gallery/preview_cycle.dart';
import 'package:visual_timer/presentation/timer/rive_timer_controller.dart';

class _FakeController implements RiveTimerController {
  int finishes = 0;
  int resets = 0;

  @override
  void setProgress(double value) {}
  @override
  void setOvertime(double value) {}
  @override
  void setPaused(bool value) {}
  @override
  void fireFinish() => finishes++;
  @override
  void fireReset() => resets++;
}

Future<void> _instantDelay(Duration _) async {}

const _spec = TimerSpec(
  id: 'fake',
  name: 'Fake',
  rivAssetPath: 'assets/rive/dummy.riv',
);

Widget _host({
  required bool isActive,
  required _FakeController controller,
  required VoidCallback onCycleComplete,
}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 200,
        height: 200,
        child: GalleryCard(
          index: 0,
          spec: _spec,
          isActive: isActive,
          onVisibilityChanged: (_, _) {},
          onCycleComplete: onCycleComplete,
          onTap: () {},
          controllerFactory: () => controller,
          cycleFactory: () => PreviewCycle(delay: _instantDelay),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  testWidgets(
    'when active, runs preview cycle, fires finish exactly once, then signals completion',
    (tester) async {
      final controller = _FakeController();
      var completed = 0;

      await tester.pumpWidget(_host(
        isActive: true,
        controller: controller,
        onCycleComplete: () => completed++,
      ));
      await tester.pumpAndSettle();

      expect(controller.finishes, 1,
          reason: 'FinishReached must fire the finish trigger exactly once');
      expect(completed, 1, reason: 'onCycleComplete must fire on stream done');
    },
  );

  testWidgets('inactive card does not fire finish or completion',
      (tester) async {
    final controller = _FakeController();
    var completed = 0;

    await tester.pumpWidget(_host(
      isActive: false,
      controller: controller,
      onCycleComplete: () => completed++,
    ));
    await tester.pumpAndSettle();

    expect(controller.finishes, 0);
    expect(completed, 0);
  });
}
