import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../features/gems/application/providers.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  static const _paths = [
    '/home',
    '/gems',
    '/festivals',
    '/tickets',
    '/profile',
  ];

  int get _index {
    for (var i = 0; i < _paths.length; i++) {
      if (currentPath.startsWith(_paths[i])) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final showNav =
        ref.watch(showBottomNavProvider) || !currentPath.startsWith('/gems');
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        reverseDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (child, animation) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.015),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
        // Key on the tab index, not the full path, so changing a query string
        // or opening a nested route does not replay the transition.
        child: KeyedSubtree(key: ValueKey<int>(_index), child: child),
      ),
      bottomNavigationBar: showNav
          ? DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.outline, width: 0.8),
                ),
              ),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (index) {
                  if (index == _index) return;
                  context.go(_paths[index]);
                },
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home),
                    label: l10n.home,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.diamond_outlined),
                    selectedIcon: const Icon(Icons.diamond),
                    label: l10n.gems,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.celebration_outlined),
                    selectedIcon: const Icon(Icons.celebration),
                    label: l10n.festivals,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.confirmation_number_outlined),
                    selectedIcon: const Icon(Icons.confirmation_number),
                    label: l10n.tickets,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.person_outline),
                    selectedIcon: const Icon(Icons.person),
                    label: l10n.profile,
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
