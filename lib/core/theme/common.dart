import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// White card with a thin blue-grey border and a very soft shadow.
/// Replaces the cream cards on Home, Tickets, Profile grid and Gems.
class HimalCard extends StatelessWidget {
  const HimalCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.md,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: shape,
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Dark gradient card for upcoming festival, festival list, My tickets
/// banner and the profile header. White text, sun-yellow for dates.
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.gradient = AppGradients.hero,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.radius = AppRadius.lg,
    this.watermark,
  });

  final Widget child;
  final Gradient gradient;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Large faint icon in the corner (replaces the old triangle shape).
  final IconData? watermark;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: Stack(
          children: [
            if (watermark != null)
              Positioned(
                right: -18,
                top: -18,
                child: Icon(
                  watermark,
                  size: 150,
                  color: AppColors.white.withValues(alpha: 0.08),
                ),
              ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rounded label: "UNESCO", "Temple", "Kathmandu", "Easy".
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    this.background = AppColors.sun,
    this.foreground = AppColors.navy,
    this.icon,
  });

  /// Category chip for hidden gems, e.g. Pill.category('Temple').
  factory Pill.category(String name, {Key? key}) => Pill(
    name,
    key: key,
    background: AppColors.categoryColor(name),
    foreground: AppColors.white,
  );

  /// Frosted pill on top of a gradient card, e.g. the location tag.
  factory Pill.onDark(String label, {Key? key, IconData? icon}) => Pill(
    label,
    key: key,
    icon: icon,
    background: AppColors.white.withValues(alpha: 0.18),
    foreground: AppColors.white,
  );

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Replaces the gold gradient with the mountain icon on site, gem and
/// ticket cards while real photos are not available.
class ImagePlaceholder extends StatelessWidget {
  const ImagePlaceholder({
    super.key,
    this.icon = Icons.landscape_outlined,
    this.radius = AppRadius.md,
  });

  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppGradients.placeholder,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: Icon(
          icon,
          size: 36,
          color: AppColors.navy.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

/// "Heritage Sites  ......  See all" row used above every Home section.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('See all')),
        ],
      ),
    );
  }
}
