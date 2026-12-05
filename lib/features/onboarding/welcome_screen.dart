import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/language_menu.dart';
import '../../l10n/generated/app_localizations.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    // The welcome page is deliberately one non-scrolling screen. Clamp very
    // large system text scaling so the CTA card cannot grow past the display;
    // the hero block below also scales down when vertical space is tight.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.account_balance_outlined,
                            color: AppColors.gold,
                            size: 24,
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
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final logoSize = (constraints.maxHeight * 0.30)
                                .clamp(56.0, 108.0);
                            // The hero keeps its natural size when there is
                            // room and gently scales down when the CTA card or
                            // the system text scale leaves less height.
                            return Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: constraints.maxWidth,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _HeroMark(size: logoSize),
                                      const SizedBox(height: 16),
                                      Text(
                                        l10n.welcomeHeadline,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.displaySmall
                                            ?.copyWith(
                                              color: AppColors.creamLight,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        l10n.tagline,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: AppColors.gold,
                                              letterSpacing: 2.5,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                        decoration: const BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.discover,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.welcomeBody,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.muted,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.forest,
                                minimumSize: const Size.fromHeight(44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: () => context.push('/onboarding'),
                              child: Text(l10n.getStarted),
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                              ),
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
      ),
    );
  }
}

/// Circular temple mark used at the top of the welcome hero.
class _HeroMark extends StatelessWidget {
  const _HeroMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.7)),
      ),
      child: Center(
        child: Container(
          width: size * 0.79,
          height: size * 0.79,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.creamLight.withValues(alpha: 0.08),
          ),
          child: Icon(
            Icons.temple_hindu_outlined,
            color: AppColors.gold,
            size: size * 0.38,
          ),
        ),
      ),
    );
  }
}
