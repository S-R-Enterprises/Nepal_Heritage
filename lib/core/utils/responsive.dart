import 'package:flutter/material.dart';

/// Small helpers for layouts that used to assume one phone width/height.
/// Values still use dp, but they now follow the device width and the user's
/// text-scale setting instead of staying identical on every screen.
class Responsive {
  const Responsive._();

  static double get _breakpoint => 360;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _breakpoint;

  /// Horizontal page margin. Narrow phones get 16 dp so two-column grids and
  /// hero cards keep breathing room instead of looking pinched; wider phones
  /// keep the roomier 20 dp margin the rest of the app was designed around.
  static double gutter(BuildContext context) => isCompact(context) ? 16 : 20;

  /// Standard page padding that stays aligned with [gutter].
  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 0,
    double bottom = 0,
  }) => EdgeInsets.fromLTRB(gutter(context), top, gutter(context), bottom);

  /// Heights grow with the user's text scale so cards never clip enlarged
  /// text; they do not shrink just because the device is narrow.
  static double scaled(BuildContext context, double value) =>
      value * MediaQuery.textScalerOf(context).scale(1);

  /// Height for a grid tile that has artwork plus a fixed block of text.
  ///
  /// [aspectRatio] keeps the artwork proportional to the tile width while
  /// [textRoom] adds the extra height enlarged labels need, so a fixed
  /// `childAspectRatio` never squeezes or clips the text at high font scales.
  static double gridExtent(
    BuildContext context, {
    required double availableWidth,
    required int columns,
    required double aspectRatio,
    double spacing = 12,
    double textRoom = 0,
  }) {
    final tileWidth = (availableWidth - spacing * (columns - 1)) / columns;
    final extra = (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
      0.0,
      1.0,
    );
    return tileWidth / aspectRatio + extra * textRoom;
  }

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
