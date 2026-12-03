import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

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
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: height,
        child: url == null || url!.isEmpty
            ? _placeholder()
            : LayoutBuilder(
                builder: (context, constraints) {
                  // Decode at the size actually painted on screen instead of
                  // the full camera resolution. This cuts cache memory and
                  // first-frame raster cost for the gallery/grid.
                  final dpr = MediaQuery.devicePixelRatioOf(context);
                  final cacheWidth =
                      constraints.hasBoundedWidth &&
                          constraints.maxWidth.isFinite &&
                          constraints.maxWidth > 0
                      ? (constraints.maxWidth * dpr).round()
                      : null;
                  return CachedNetworkImage(
                    imageUrl: url!,
                    fit: fit,
                    width: width,
                    height: height,
                    memCacheWidth: cacheWidth,
                    maxWidthDiskCache: cacheWidth,
                    placeholder: (context, value) => _placeholder(),
                    errorWidget: (context, value, error) => _placeholder(),
                  );
                },
              ),
      ),
    );
  }

  Widget _placeholder() {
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
          placeholderIcon,
          color: AppColors.forest.withValues(alpha: 0.55),
          size: 32,
        ),
      ),
    );
  }
}
