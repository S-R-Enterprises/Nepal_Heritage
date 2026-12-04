import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../network/api_exception.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

final NumberFormat _npr = NumberFormat.decimalPattern('en_US');
final NumberFormat _xp = NumberFormat.decimalPattern('en_US');
final RegExp _whitespace = RegExp(r'\s+');

// DateFormat construction parses the locale's patterns, which is surprisingly
// expensive when called once per list tile. Cache one instance per pattern and
// locale for the lifetime of the app.
final Map<String, DateFormat> _dateFormats = <String, DateFormat>{};

DateFormat _dateFormat(String pattern, String locale) => _dateFormats.putIfAbsent(
      '$pattern|$locale',
      () => DateFormat(pattern, locale),
    );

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
  return _dateFormat('d MMM yyyy', locale).format(date);
}

String formatShortDate(DateTime? date, String locale) {
  if (date == null) return '';
  return _dateFormat('d MMM', locale).format(date);
}

String formatTime(DateTime? date, String locale) {
  if (date == null) return '';
  return _dateFormat('Hm', locale).format(date);
}

String formatDateRange(DateTime? start, DateTime? end, String locale) {
  if (start == null || end == null) return '';
  if (start.year == end.year && start.month == end.month) {
    return '${_dateFormat('d', locale).format(start)} – ${_dateFormat('d MMM yyyy', locale).format(end)}';
  }
  return '${_dateFormat('d MMM', locale).format(start)} – ${_dateFormat('d MMM yyyy', locale).format(end)}';
}

String initialsOf(String name) {
  final parts = name.trim().split(_whitespace).where((part) => part.isNotEmpty);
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

String heritageTypeLabel(String? type, AppLocalizations l10n) {
  switch (type) {
    case 'durbar_square':
      return l10n.heritageDurbarSquare;
    case 'stupa':
      return l10n.heritageStupa;
    case 'temple':
      return l10n.heritageTemple;
    case 'palace':
      return l10n.heritagePalace;
    case 'monastery':
      return l10n.heritageMonastery;
    case 'fort':
      return l10n.heritageFort;
    case 'museum':
      return l10n.heritageMuseum;
    default:
      if (type == null || type.isEmpty) return l10n.heritageOther;
      return type
          .split(RegExp(r'[_\s-]+'))
          .where((part) => part.isNotEmpty)
          .map((part) => part[0].toUpperCase() + part.substring(1))
          .join(' ');
  }
}

String ticketCategoryLabel(String category, AppLocalizations l10n) {
  switch (category) {
    case 'nepali':
      return l10n.ticketCategoryNepali;
    case 'saarc':
      return l10n.ticketCategorySaarc;
    default:
      return l10n.ticketCategoryForeign;
  }
}

String bookingStatusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'paid':
      return l10n.statusPaid;
    case 'cancelled':
      return l10n.statusCancelled;
    case 'expired':
      return l10n.statusExpired;
    case 'refunded':
      return l10n.statusRefunded;
    default:
      return l10n.statusAwaitingPayment;
  }
}

String ticketStatusLabel(String status, AppLocalizations l10n) {
  switch (status) {
    case 'used':
      return l10n.statusUsed;
    case 'expired':
      return l10n.statusExpired;
    case 'cancelled':
      return l10n.statusCancelled;
    default:
      return l10n.statusValid;
  }
}

String gatewayLabel(String gateway) {
  switch (gateway) {
    case 'esewa':
      return 'eSewa';
    case 'khalti':
      return 'Khalti';
    default:
      return gateway;
  }
}

String errorText(Object error, AppLocalizations l10n) {
  if (error is ApiException) {
    if (error.isNetwork) return l10n.networkError;
    return error.message;
  }
  return l10n.genericError;
}
