import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({
    super.key,
    required this.status,
    this.serverStatus,
  });

  final String status;
  final String? serverStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Color color;
    final String label;

    if (status == 'sent') {
      switch (serverStatus) {
        case 'published':
          color = AppColors.success;
          label = l10n.syncPublished;
          break;
        case 'not_accepted':
          color = AppColors.danger;
          label = l10n.syncNotAccepted;
          break;
        default:
          color = AppColors.cyan;
          label = l10n.syncInReview;
      }
    } else {
      switch (status) {
        case 'pending':
          color = AppColors.goldDeep;
          label = l10n.syncPending;
          break;
        case 'uploading':
          color = AppColors.cyan;
          label = l10n.syncUploading;
          break;
        case 'failed':
          color = AppColors.danger;
          label = l10n.syncFailed;
          break;
        case 'rejected_local':
          color = AppColors.danger;
          label = l10n.syncRejected;
          break;
        default:
          color = AppColors.muted;
          label = l10n.syncDraft;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontSize: 10,
            ),
      ),
    );
  }
}
