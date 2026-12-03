import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nepal_heritage/core/widgets/short_swipe_page_scroll_physics.dart';

const _viewport = 1000.0;

FixedScrollMetrics _metrics(double pixels) => FixedScrollMetrics(
  minScrollExtent: 0,
  maxScrollExtent: _viewport * 3,
  pixels: pixels,
  viewportDimension: _viewport,
  axisDirection: AxisDirection.right,
  devicePixelRatio: 3,
);

/// Runs the ballistic simulation until it settles and returns its resting
/// offset, or null when no simulation is needed.
double? _restingOffset(
  ScrollPhysics physics,
  FixedScrollMetrics metrics,
  double velocity,
) {
  final simulation = physics.createBallisticSimulation(metrics, velocity);
  if (simulation == null) return null;
  var time = 0.0;
  while (!simulation.isDone(time) && time < 10) {
    time += 0.05;
  }
  return simulation.x(time);
}

void main() {
  test('a short drag past the threshold turns the page', () {
    final offset = _restingOffset(
      const ShortSwipePageScrollPhysics(),
      _metrics(_viewport * 0.2),
      0,
    );

    expect(offset, closeTo(_viewport, 1));
  });

  test(
    'the default physics keeps the page until half the screen is dragged',
    () {
      final offset = _restingOffset(
        const PageScrollPhysics(),
        _metrics(_viewport * 0.2),
        0,
      );

      expect(offset, closeTo(0, 1));
    },
  );

  test('a drag below the threshold springs back', () {
    final offset = _restingOffset(
      const ShortSwipePageScrollPhysics(),
      _metrics(_viewport * 0.1),
      0,
    );

    expect(offset, closeTo(0, 1));
  });

  test('a flick turns the page without crossing the drag threshold', () {
    final offset = _restingOffset(
      const ShortSwipePageScrollPhysics(),
      _metrics(_viewport * 0.05),
      1200,
    );

    expect(offset, closeTo(_viewport, 1));
  });

  test('a flick backwards returns to the previous page', () {
    final offset = _restingOffset(
      const ShortSwipePageScrollPhysics(),
      _metrics(_viewport * 1.2),
      -1200,
    );

    expect(offset, closeTo(_viewport, 1));
  });

  test('applyTo keeps the threshold and the parent physics', () {
    const physics = ShortSwipePageScrollPhysics(threshold: 0.25);
    final applied = physics.applyTo(const BouncingScrollPhysics());

    expect(applied.threshold, 0.25);
    expect(applied.parent, isA<BouncingScrollPhysics>());
  });
}
