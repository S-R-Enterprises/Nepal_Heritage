import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nepal_heritage/features/gems/data/location_service.dart';
import 'package:nepal_heritage/features/gems/presentation/widgets/location_help_dialog.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

Widget _card({
  required LocationStatus status,
  required VoidCallback onAllow,
  required Future<bool> Function(LocationStatus status) onOpenSettings,
}) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: LocationHelpCard(
        status: status,
        onAllow: onAllow,
        onOpenSettings: onOpenSettings,
      ),
    ),
  );
}

void main() {
  testWidgets('a recoverable denial offers Allow and never opens settings', (
    tester,
  ) async {
    var allowed = 0;
    var opened = 0;
    await tester.pumpWidget(
      _card(
        status: LocationStatus.denied,
        onAllow: () => allowed++,
        onOpenSettings: (_) async {
          opened++;
          return true;
        },
      ),
    );

    expect(find.text('Allow location'), findsOneWidget);
    await tester.tap(find.text('Allow location'));
    expect(allowed, 1);
    expect(opened, 0);
  });

  testWidgets('a permanent denial offers only Open settings', (tester) async {
    LocationStatus? opened;
    await tester.pumpWidget(
      _card(
        status: LocationStatus.deniedForever,
        onAllow: () => fail('a permanent denial must not show the dialog'),
        onOpenSettings: (status) async {
          opened = status;
          return true;
        },
      ),
    );

    expect(find.text('Allow location'), findsNothing);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(opened, LocationStatus.deniedForever);
  });

  testWidgets('a disabled GPS service opens location settings', (tester) async {
    LocationStatus? opened;
    await tester.pumpWidget(
      _card(
        status: LocationStatus.serviceOff,
        onAllow: () => fail('service off must not show the permission dialog'),
        onOpenSettings: (status) async {
          opened = status;
          return true;
        },
      ),
    );

    expect(find.text('Location is off'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(opened, LocationStatus.serviceOff);
  });
}
