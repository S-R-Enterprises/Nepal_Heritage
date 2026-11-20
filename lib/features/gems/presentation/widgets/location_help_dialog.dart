import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/location_service.dart';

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
      title: Text(isOff ? l10n.locationServiceOffTitle : l10n.locationPermissionTitle),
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
