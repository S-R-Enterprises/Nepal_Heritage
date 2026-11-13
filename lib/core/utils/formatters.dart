import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../network/api_exception.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

final NumberFormat _npr = NumberFormat.decimalPattern('en_US');
final NumberFormat _xp = NumberFormat.decimalPattern('en_US');

String formatNpr(num? value) {
  if (value == null) return '—';
  return 'Rs ${_npr.format(value)}';
}

String formatNumber(num? value) {
  if (value == null) return '0';
  return _xp.format(value);
}

String formatDate(DateTime? date, String locale) {
  if (date == null) return '';
  return DateFormat('d MMM yyyy', locale).format(date);
}

String formatShortDate(DateTime? date, String locale) {
  if (date == null) return '';
  return DateFormat('d MMM', locale).format(date);
}

String formatDateRange(DateTime? start, DateTime? end, String locale) {
  if (start == null || end == null) return '';
  if (start.year == end.year && start.month == end.month) {
    return '${DateFormat('d', locale).format(start)} – ${DateFormat('d MMM yyyy', locale).format(end)}';
  }
  return '${DateFormat('d MMM', locale).format(start)} – ${DateFormat('d MMM yyyy', locale).format(end)}';
}

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  if (parts.isEmpty) return 'NH';
  String first(String value) => value.substring(0, 1).toUpperCase();
  if (parts.length == 1) return first(parts.first);
  return '${first(parts.first)}${first(parts.last)}';
}

String difficultyLabel(String difficulty, AppLocalizations l10n) {
  switch (difficulty) {
    case 'easy':
      return l10n.difficultyEasy;
    case 'hard':
      return l10n.difficultyHard;
    default:
      return l10n.difficultyModerate;
  }
}

String gemCategoryLabel(String category, AppLocalizations l10n) {
  switch (category) {
    case 'viewpoint':
      return l10n.categoryViewpoint;
    case 'temple':
      return l10n.categoryTemple;
    case 'eatery':
      return l10n.categoryEatery;
    case 'trail':
      return l10n.categoryTrail;
    default:
      return l10n.categoryOther;
  }
}

String errorText(Object error, AppLocalizations l10n) {
  if (error is ApiException) {
    if (error.isNetwork) return l10n.networkError;
    return error.message;
  }
  return l10n.genericError;
}
