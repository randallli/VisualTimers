import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;
import 'package:visual_timer/core/rive_contract.dart';
import 'package:visual_timer/core/rive_contract_check.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('Rive assets contract validation', () {
    const assetPaths = [
      'assets/rive/sand.riv',
      'assets/rive/candle.riv',
      'assets/rive/orbit.riv',
    ];

    for (final assetPath in assetPaths) {
      testWidgets(
        '$assetPath loads and honors OverTimer contract',
        (tester) async {
          rive.RiveLoaded? loadedState;
          rive.RiveFailed? failedState;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: rive.RiveWidgetBuilder(
                  fileLoader: rive.FileLoader.fromAsset(
                    assetPath,
                    riveFactory: rive.Factory.flutter,
                  ),
                  stateMachineSelector:
                      const rive.StateMachineNamed(kStateMachineName),
                  dataBind: rive.DataBind.auto(),
                  builder: (context, state) {
                    if (state is rive.RiveLoaded) {
                      loadedState = state;
                    } else if (state is rive.RiveFailed) {
                      failedState = state;
                    }
                    return switch (state) {
                      rive.RiveLoaded() => const SizedBox(),
                      rive.RiveLoading() => const SizedBox(),
                      rive.RiveFailed() => const SizedBox(),
                    };
                  },
                  onLoaded: (_) {},
                ),
              ),
            ),
          );

          // Pump until loaded or failed (with timeout)
          for (int i = 0; i < 50 && loadedState == null && failedState == null; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }

          // If load failed, the state machine or file doesn't exist
          expect(
            failedState,
            isNull,
            reason:
                '$assetPath: failed to load or state machine "$kStateMachineName" not found',
          );

          expect(
            loadedState,
            isNotNull,
            reason: '$assetPath: failed to load',
          );

          // Check contract
          final probe = ViewModelInstanceProbe(loadedState!.viewModelInstance!);
          final missing = missingContractMembers(probe);

          expect(
            missing,
            isEmpty,
            reason:
                '$assetPath: ViewModel is missing ${missing.join(', ')} — see assets/rive/README.md',
          );
        },
      );
    }
  });
}
