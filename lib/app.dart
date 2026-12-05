import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_messenger.dart';
import 'core/router/app_router.dart';
import 'features/bootstrap/dashboard_prefetch.dart';
import 'features/gems/application/providers.dart';
import 'features/notifications/push_notifications.dart';
import 'core/storage/app_preferences.dart';
import 'core/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

class NepalHeritageApp extends ConsumerWidget {
  const NepalHeritageApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Warm the tab providers during startup, before the splash hands off.
    ref.watch(dashboardPrefetchProvider);
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeControllerProvider);
    // Keep the connectivity / app-resume / login sync triggers alive for the
    // whole session. The trigger no-ops until a user is signed in.
    ref.watch(syncTriggerProvider);
    // Register for OS push after the first frame; this never blocks startup.
    ref.watch(pushBootstrapProvider);

    return MaterialApp.router(
      scaffoldMessengerKey: appMessengerKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) {
        // Respect the OS text size up to the WCAG 2.0 maximum (200%). Screens
        // are laid out to reflow rather than clip at large sizes.
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 2,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
