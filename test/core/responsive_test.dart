import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nepal_heritage/core/utils/responsive.dart';

Future<double> _measure(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  required double Function(BuildContext context) measure,
}) async {
  late double result;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            result = measure(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );
  return result;
}

void main() {
  testWidgets('heights follow text scale but not phone width', (tester) async {
    final narrow = await _measure(
      tester,
      size: const Size(300, 640),
      measure: (context) => Responsive.scaled(context, 120),
    );
    final wide = await _measure(
      tester,
      size: const Size(420, 900),
      measure: (context) => Responsive.scaled(context, 120),
    );
    final largeText = await _measure(
      tester,
      size: const Size(300, 640),
      textScale: 1.5,
      measure: (context) => Responsive.scaled(context, 120),
    );

    expect(narrow, 120);
    expect(wide, 120);
    expect(largeText, 180);
  });

  testWidgets('card widths shrink on narrow phones', (tester) async {
    final narrow = await _measure(
      tester,
      size: const Size(300, 640),
      measure: (context) => Responsive.cardWidth(context, 240),
    );
    final normal = await _measure(
      tester,
      size: const Size(390, 844),
      measure: (context) => Responsive.cardWidth(context, 240),
    );

    expect(narrow, closeTo(206.4, 0.01));
    expect(normal, 240);
  });

  testWidgets('grid tiles grow for large text without widening', (
    tester,
  ) async {
    final normal = await _measure(
      tester,
      size: const Size(320, 568),
      measure: (context) => Responsive.gridExtent(
        context,
        availableWidth: 288,
        columns: 2,
        aspectRatio: 0.72,
        textRoom: 40,
      ),
    );
    final largeText = await _measure(
      tester,
      size: const Size(320, 568),
      textScale: 1.5,
      measure: (context) => Responsive.gridExtent(
        context,
        availableWidth: 288,
        columns: 2,
        aspectRatio: 0.72,
        textRoom: 40,
      ),
    );

    // (288 - 12) / 2 = 138 wide; 138 / 0.72 = 191.67 tall.
    expect(normal, closeTo(191.67, 0.01));
    // Half a text step adds 20 dp for the enlarged labels.
    expect(largeText, closeTo(211.67, 0.01));
  });

  testWidgets('dialogs never exceed the available phone width', (tester) async {
    final width = await _measure(
      tester,
      size: const Size(320, 568),
      measure: (context) => Responsive.dialogWidth(context, 440),
    );

    expect(width, 272);
  });
}
