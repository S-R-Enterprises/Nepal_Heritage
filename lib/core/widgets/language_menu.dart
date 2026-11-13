import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/app_preferences.dart';
import '../theme/app_colors.dart';
import '../../l10n/generated/app_localizations.dart';

class LanguageMenuButton extends ConsumerWidget {
  const LanguageMenuButton({super.key, this.color = AppColors.forest});

  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;

    return PopupMenuButton<String>(
      tooltip: l10n.language,
      icon: Icon(Icons.translate, color: color),
      onSelected: (code) {
        ref.read(localeControllerProvider.notifier).setLocale(Locale(code));
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'en',
          child: Row(
            children: [
              if (current == 'en')
                const Icon(Icons.check, size: 18, color: AppColors.forest),
              if (current == 'en') const SizedBox(width: 8),
              Text(l10n.english),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'ne',
          child: Row(
            children: [
              if (current == 'ne')
                const Icon(Icons.check, size: 18, color: AppColors.forest),
              if (current == 'ne') const SizedBox(width: 8),
              Text(l10n.nepali),
            ],
          ),
        ),
      ],
    );
  }
}
