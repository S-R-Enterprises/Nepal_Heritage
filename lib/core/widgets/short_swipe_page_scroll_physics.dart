import 'package:flutter/widgets.dart';

/// Page snapping that turns the page after a short drag.
///
/// Flutter's default [PageScrollPhysics] waits until the user has dragged more
/// than half the viewport before committing to the next page. That makes a
/// camera screen opened by swiping feel unresponsive on tall phones. This
/// physics keeps the same spring settling but uses [threshold] (a fraction of
/// the viewport) instead of 0.5 to decide the target page.
class ShortSwipePageScrollPhysics extends ScrollPhysics {
  const ShortSwipePageScrollPhysics({super.parent, this.threshold = 0.18})
    : assert(threshold > 0 && threshold < 0.5);

  /// Fraction of the viewport the user must drag before the page turns.
  final double threshold;

  @override
  ShortSwipePageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return ShortSwipePageScrollPhysics(
      parent: buildParent(ancestor),
      threshold: threshold,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Let the parent handle settling back inside the scrollable range.
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final tolerance = toleranceFor(position);
    final page = position.pixels / position.viewportDimension;
    final lowerPage = page.floorToDouble();

    final double targetPage;
    if (velocity < -tolerance.velocity) {
      targetPage = lowerPage;
    } else if (velocity > tolerance.velocity) {
      targetPage = lowerPage + 1;
    } else if (page - lowerPage >= threshold) {
      targetPage = lowerPage + 1;
    } else {
      targetPage = lowerPage;
    }

    final target = targetPage * position.viewportDimension;
    if (target == position.pixels) return null;

    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
