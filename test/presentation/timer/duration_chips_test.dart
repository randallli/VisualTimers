import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/presentation/timer/duration_chips.dart';

void main() {
  testWidgets('renders six preset chips and reports selection', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DurationChips(
          selected: 300,
          onSelected: (value) => selected = value,
        ),
      ),
    ));
    expect(find.text('1m'), findsOneWidget);
    expect(find.text('30m'), findsOneWidget);
    await tester.tap(find.text('10m'));
    expect(selected, 600);
  });
}
