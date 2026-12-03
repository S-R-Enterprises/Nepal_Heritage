import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/providers.dart';

/// The only screen allowed to show a location permission dialog. It appears
/// once, before the camera, and never blocks the rest of the app.
class LocationOnboardingScreen extends ConsumerStatefulWidget {
  const LocationOnboardingScreen({super.key});

  @override
  ConsumerState<LocationOnboardingScreen> createState() =>
      _LocationOnboardingScreenState();
}

class _LocationOnboardingScreenState
    extends ConsumerState<LocationOnboardingScreen> {
  bool _busy = false;

  Future<void> _continue({required bool ask}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    try {
      final onboarding = ref.read(locationOnboardingProvider);
      if (ask) {
        await onboarding.askOnce(ref.read(locationServiceProvider));
      } else {
        await onboarding.skip();
      }
      ref.read(locationPromptedProvider.notifier).markAsked();
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/gems');
      }
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(l10n.locationPermissionTitle),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.add_location_alt_outlined,
                size: 72,
                color: AppColors.purple,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.locationOnboardingTitle,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.locationOnboardingBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _busy ? null : () => _continue(ask: true),
                icon: const Icon(Icons.location_on_outlined),
                label: Text(l10n.allowLocation),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => _continue(ask: false),
                child: Text(l10n.maybeLater),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
