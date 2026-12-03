import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_heritage/core/widgets/tap_scale.dart';

void main() {
  testWidgets('shrinks while pressed and restores after release', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TapScale(
              onTap: () => taps++,
              child: const SizedBox(
                key: Key('target'),
                width: 120,
                height: 120,
              ),
            ),
          ),
        ),
      ),
    );

    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    expect(scale(), 1);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('target'))),
    );
    await tester.pump();

    expect(scale(), lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(scale(), 1);
    expect(taps, 1);
  });

  testWidgets('cancels the press when the finger starts scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TapScale(
              onTap: () {},
              child: const SizedBox(
                key: Key('target'),
                width: 120,
                height: 120,
              ),
            ),
          ),
        ),
      ),
    );

    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('target'))),
    );
    await tester.pump();
    expect(scale(), lessThan(1));

    await gesture.moveBy(const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(scale(), 1);

    await gesture.up();
  });

  testWidgets('does not react when disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TapScale(
              enabled: false,
              onTap: () => taps++,
              child: const SizedBox(
                key: Key('target'),
                width: 120,
                height: 120,
              ),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('target'))),
    );
    await tester.pump();

    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(taps, 0);
  });
}
