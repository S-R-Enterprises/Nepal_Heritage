import 'package:flutter/material.dart';

/// Small helpers for layouts that used to assume one phone width/height.
/// Values still use dp, but they now follow the device width and the user's
/// text-scale setting instead of staying identical on every screen.
class Responsive {
  const Responsive._();

  static double get _breakpoint => 360;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _breakpoint;

  /// Heights grow with the user's text scale so cards never clip enlarged
  /// text; they do not shrink just because the device is narrow.
  static double scaled(BuildContext context, double value) =>
      value * MediaQuery.textScalerOf(context).scale(1);

  /// Card widths shrink on narrow phones so two-column grids and horizontal
  /// lists keep breathing room instead of overlapping.
  static double cardWidth(BuildContext context, double value) {
    final width = MediaQuery.sizeOf(context).width;
    final widthFactor = width < 320 ? 0.86 : (width < _breakpoint ? 0.93 : 1.0);
    return scaled(context, value) * widthFactor;
  }

  /// Dialogs keep their preferred width on tablets, but never exceed the
  /// available phone width once the dialog's own padding is accounted for.
  static double dialogWidth(BuildContext context, double preferred) {
    final available = MediaQuery.sizeOf(context).width - 48;
    return available < preferred ? available : preferred;
  }
}
