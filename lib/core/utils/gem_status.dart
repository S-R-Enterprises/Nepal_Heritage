import '../../l10n/generated/app_localizations.dart';

/// Localised label for a gem moderation status.
String gemStatusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'approved':
      return l10n.statusApproved;
    case 'rejected':
      return l10n.statusRejected;
    case 'needs_changes':
      return l10n.statusNeedsChanges;
    default:
      return l10n.statusPending;
  }
}
