import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/location_service.dart';
import '../../data/models/captured_fix.dart';

class AccuracyChip extends StatelessWidget {
  const AccuracyChip({super.key, required this.fix, this.weakOverride = false});

  final CapturedFix? fix;
  final bool weakOverride;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accuracy = fix?.accuracyM;
    final color = accuracy == null
        ? AppColors.muted
        : accuracy <= LocationService.greenM
            ? AppColors.success
            : accuracy <= LocationService.goodEnoughM
                ? AppColors.goldDeep
                : AppColors.danger;

    final label = accuracy == null
        ? l10n.gpsLocating
        : accuracy <= LocationService.greenM
            ? l10n.gpsGood(accuracy.toStringAsFixed(0))
            : accuracy <= LocationService.goodEnoughM
                ? l10n.gpsAccuracy(accuracy.toStringAsFixed(0))
                : l10n.gpsWeak(accuracy.toStringAsFixed(0));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep.withValues(alpha: 0.82),
        border: Border.all(color: color.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.gps_fixed, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (fix?.isMocked ?? false) ...[
            const SizedBox(width: 8),
            const Icon(Icons.warning_amber_rounded,
                size: 16, color: AppColors.goldDeep),
          ],
          if (weakOverride) ...[
            const SizedBox(width: 8),
            const Icon(Icons.verified_user_outlined,
                size: 16, color: AppColors.goldDeep),
          ],
        ],
      ),
    );
  }
}
