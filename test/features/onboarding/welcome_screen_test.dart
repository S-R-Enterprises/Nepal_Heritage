import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nepal_heritage/core/storage/app_preferences.dart';
import 'package:nepal_heritage/core/theme/app_theme.dart';
import 'package:nepal_heritage/features/onboarding/welcome_screen.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

Future<void> _pumpWelcome(
  WidgetTester tester, {
  required Size size,
  required EdgeInsets insets,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: insets,
              textScaler: TextScaler.linear(textScale),
            ),
            child: const WelcomeScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final device in <({String name, Size size, EdgeInsets insets})>[
    (
      name: '360x800 phone',
      size: const Size(360, 800),
      insets: const EdgeInsets.only(top: 24, bottom: 40),
    ),
    (
      name: '400x711 phone',
      size: const Size(400, 711),
      insets: const EdgeInsets.only(top: 24, bottom: 48),
    ),
  ]) {
    for (final scale in <double>[1, 1.4]) {
      testWidgets('Welcome fits without scrolling on a ${device.name} at '
          '${scale}x text', (tester) async {
        await _pumpWelcome(
          tester,
          size: device.size,
          insets: device.insets,
          textScale: scale,
        );

        expect(tester.takeException(), isNull);

        // Nothing on this page should be scrollable.
        expect(find.byType(Scrollable), findsNothing);

        final l10n = AppLocalizations.of(
          tester.element(find.text('Get Started')),
        );
        final texts = <String>[
          l10n.appTitle,
          l10n.welcomeHeadline,
          l10n.tagline,
          l10n.discover,
          l10n.welcomeBody,
          l10n.getStarted,
          l10n.login,
        ];

        final screen = Offset.zero & device.size;
        final content = Rect.fromLTRB(
          screen.left,
          screen.top + device.insets.top,
          screen.right,
          screen.bottom - device.insets.bottom,
        );

        for (final text in texts) {
          final finder = find.text(text);
          expect(finder, findsOneWidget, reason: 'missing "$text"');

          final rect = tester.getRect(finder);
          expect(
            rect.top,
            greaterThanOrEqualTo(content.top - 0.5),
            reason: '"$text" is clipped above the safe area',
          );
          expect(
            rect.bottom,
            lessThanOrEqualTo(content.bottom + 0.5),
            reason: '"$text" is clipped below the safe area',
          );
          expect(
            rect.left,
            greaterThanOrEqualTo(content.left - 0.5),
            reason: '"$text" is clipped on the left',
          );
          expect(
            rect.right,
            lessThanOrEqualTo(content.right + 0.5),
            reason: '"$text" is clipped on the right',
          );
        }
      });
    }
  }
}
