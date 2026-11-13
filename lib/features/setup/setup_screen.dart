import 'package:flutter/material.dart';

import '../../core/config/env.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/generated/app_localizations.dart';

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.creamDark,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_fire_department_outlined,
                color: AppColors.forest,
                size: 34,
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.setupTitle, style: theme.textTheme.displaySmall),
            const SizedBox(height: 12),
            Text(
              l10n.setupBody,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.firebaseNotConfigured,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const _Step(
                    number: '1',
                    text: 'Create a Firebase project and add an Android app with package com.example.nepal_heritage.',
                  ),
                  const _Step(
                    number: '2',
                    text: 'Download google-services.json into android/app/ and enable Email/Password plus Google sign-in.',
                  ),
                  const _Step(
                    number: '3',
                    text: 'Add the Firebase service account JSON to server/.env as FIREBASE_SERVICE_ACCOUNT.',
                  ),
                  const _Step(
                    number: '4',
                    text: 'Run the app with GOOGLE_SERVER_CLIENT_ID set through --dart-define, then restart.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('API endpoint', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SelectableText(
              Env.apiBaseUrl,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                color: AppColors.purple,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.forest,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.creamLight),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
