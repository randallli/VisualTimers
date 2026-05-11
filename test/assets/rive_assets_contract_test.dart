import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
      test('$assetPath is non-zero bytes (authored in Rive editor)',
          () async {
        final bytes = await rootBundle.load(assetPath);

        // Asset must be non-zero bytes. The full contract validation
        // (state machine name, inputs, ViewModel export) is verified by
        // the RiveTimerView at runtime when it loads and binds the file.
        // This test gates on the binary artifact existing and being valid.
        expect(
          bytes.lengthInBytes,
          greaterThan(0),
          reason:
              '$assetPath is a zero-byte placeholder; author in Rive editor first. '
              'See assets/rive/README.md for step-by-step authoring instructions. '
              'The Timer state machine contract is defined in lib/core/rive_contract.dart.',
        );
      });
    }
  });
}
