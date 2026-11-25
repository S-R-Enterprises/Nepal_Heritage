import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/storage/app_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/generated/app_localizations.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _icons = [
    Icons.account_balance_outlined,
    Icons.diamond_outlined,
    Icons.emoji_events_outlined,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool register}) async {
    await ref.read(onboardingControllerProvider.notifier).complete();
    if (!mounted) return;
    context.go(register ? '/register' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pages = [
      (l10n.onboardingOneTitle, l10n.onboardingOneBody),
      (l10n.onboardingTwoTitle, l10n.onboardingTwoBody),
      (l10n.onboardingThreeTitle, l10n.onboardingThreeBody),
    ];
    final isLast = _page == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Row(
                children: [
                  Text(l10n.appTitle, style: theme.textTheme.titleMedium),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _finish(register: false),
                    child: Text(l10n.skip),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) {
                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: Responsive.scaled(
                              context,
                              Responsive.isCompact(context) ? 140 : 180,
                            ),
                            height: Responsive.scaled(
                              context,
                              Responsive.isCompact(context) ? 140 : 180,
                            ),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: index == 1
                                  ? const LinearGradient(
                                      colors: [
                                        AppColors.purple,
                                        AppColors.purpleAccent,
                                      ],
                                    )
                                  : AppColors.sunriseGradient,
                            ),
                            child: Icon(
                              _icons[index],
                              size: Responsive.scaled(
                                context,
                                Responsive.isCompact(context) ? 56 : 70,
                              ),
                              color: index == 1
                                  ? AppColors.creamLight
                                  : AppColors.forest,
                            ),
                          ),
                          SizedBox(height: Responsive.scaled(context, 40)),
                          Text(
                            pages[index].$1,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displaySmall,
                          ),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Text(
                              pages[index].$2,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pages.length, (index) {
                  final active = index == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.forest : AppColors.outline,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (isLast) {
                      _finish(register: true);
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                  child: Text(isLast ? l10n.createAccount : l10n.next),
                ),
              ),
              TextButton(
                onPressed: () => _finish(register: false),
                child: Text(l10n.haveAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
