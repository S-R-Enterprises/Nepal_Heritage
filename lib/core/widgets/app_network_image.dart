import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Maximum decoded edge, in device pixels. Photos stored in Convex are often
/// several thousand pixels wide; decoding them at full size wastes memory even
/// when the card is only ~100 px on screen.
const int _maxDecodedEdge = 2048;

class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius = 20,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.landscape_outlined,
  });

  final String? url;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        // Several call sites size the image through their parent rather than
        // passing width/height. Constraints let us cap the decoded bitmap in
        // those cases too, without changing how the image is laid out.
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (url == null || url!.isEmpty) {
              return _ImagePlaceholder(icon: placeholderIcon);
            }
            return CachedNetworkImage(
              imageUrl: url!,
              fit: fit,
              width: width,
              height: height,
              memCacheWidth: _cachedEdge(
                _finite(width) ?? constraints.maxWidth,
                pixelRatio,
              ),
              memCacheHeight: _cachedEdge(
                _finite(height) ?? constraints.maxHeight,
                pixelRatio,
              ),
              placeholder: (_, _) => _ImagePlaceholder(icon: placeholderIcon),
              errorWidget: (_, _, _) =>
                  _ImagePlaceholder(icon: placeholderIcon),
            );
          },
        ),
      ),
    );
  }

  static double? _finite(double? value) =>
      value != null && value.isFinite ? value : null;

  /// Returns null when the dimension is unconstrained, so Flutter keeps the
  /// image's natural aspect ratio instead of distorting it.
  static int? _cachedEdge(double logicalSize, double pixelRatio) {
    // Unconstrained dimensions (double.infinity) cannot be decoded at a fixed
    // size, so leave Flutter to size the image from its constraints.
    if (!logicalSize.isFinite) return null;
    return (logicalSize * pixelRatio).round().clamp(1, _maxDecodedEdge);
  }
}

/// A widget (not a method) so the placeholder subtree stays cheap when the
/// parent rebuilds while scrolling.
class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.creamDark, AppColors.gold],
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          color: AppColors.forest.withValues(alpha: 0.55),
          size: 32,
        ),
      ),
    );
  }
}
