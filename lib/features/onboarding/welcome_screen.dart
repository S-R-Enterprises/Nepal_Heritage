import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/language_menu.dart';
import '../../l10n/generated/app_localizations.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_outlined,
                          color: AppColors.gold,
                          size: 26,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.appTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.creamLight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const LanguageMenuButton(color: AppColors.creamLight),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Center(
                      child: Container(
                        width: Responsive.scaled(context, 116),
                        height: Responsive.scaled(context, 116),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: Responsive.scaled(context, 92),
                            height: Responsive.scaled(context, 92),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.creamLight.withValues(
                                alpha: 0.08,
                              ),
                            ),
                            child: Icon(
                              Icons.temple_hindu_outlined,
                              color: AppColors.gold,
                              size: Responsive.scaled(context, 44),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      l10n.welcomeHeadline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: AppColors.creamLight,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Text(
                        l10n.tagline,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.gold,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                      decoration: const BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.discover,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.welcomeBody,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 22),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: AppColors.forest,
                            ),
                            onPressed: () => context.push('/onboarding'),
                            child: Text(l10n.getStarted),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () async {
                              await ref
                                  .read(onboardingControllerProvider.notifier)
                                  .complete();
                              if (context.mounted) context.go('/login');
                            },
                            child: Text(l10n.login),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
