import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/location_service.dart';

/// Shown instead of the camera preview when location is not usable. It never
/// opens a permission dialog by itself; [onAllow] is called only for the
/// recoverable denied case.
class LocationHelpCard extends StatelessWidget {
  const LocationHelpCard({
    super.key,
    required this.status,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final LocationStatus status;
  final VoidCallback onAllow;
  final Future<bool> Function(LocationStatus status) onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOff = status == LocationStatus.serviceOff;
    final isPermanent = status == LocationStatus.deniedForever;
    final text = isOff
        ? l10n.locationServiceOffBody
        : isPermanent
        ? l10n.locationPermissionBody
        : l10n.locationPermissionBody;
    final button = isOff || isPermanent
        ? l10n.openSettings
        : l10n.allowLocation;

    return Center(
      child: Card(
        color: AppColors.surfaceRaised,
        margin: const EdgeInsets.all(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isOff ? Icons.location_off_outlined : Icons.location_searching,
                size: 48,
                color: AppColors.goldDeep,
              ),
              const SizedBox(height: 12),
              Text(
                isOff
                    ? l10n.locationServiceOffTitle
                    : l10n.locationPermissionTitle,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: isOff || isPermanent
                    ? () => onOpenSettings(status)
                    : onAllow,
                child: Text(button),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> showLocationHelpDialog(
  BuildContext context, {
  required LocationStatus status,
  required Future<bool> Function(LocationStatus status) openSettings,
}) {
  final l10n = AppLocalizations.of(context);
  final isOff = status == LocationStatus.serviceOff;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surfaceRaised,
      icon: Icon(
        isOff ? Icons.location_off_outlined : Icons.location_searching,
        color: AppColors.goldDeep,
      ),
      title: Text(
        isOff ? l10n.locationServiceOffTitle : l10n.locationPermissionTitle,
      ),
      content: Text(
        isOff ? l10n.locationServiceOffBody : l10n.locationPermissionBody,
        style: Theme.of(dialogContext).textTheme.bodyMedium,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.openSettings),
        ),
      ],
    ),
  ).then((shouldOpen) async {
    if (shouldOpen == true) return openSettings(status);
    return null;
  });
}
