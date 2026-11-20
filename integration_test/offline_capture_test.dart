import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:nepal_heritage/features/gems/application/providers.dart';
import 'package:nepal_heritage/features/gems/data/models/captured_fix.dart';
import 'package:nepal_heritage/features/gems/data/queue_repository.dart';
import 'package:nepal_heritage/features/gems/presentation/my_submissions_screen.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('an offline capture is saved locally and appears in My submissions',
      (tester) async {
    final db = AppDatabase.forTesting();
    addTearDown(db.close);
    final queue = QueueRepository(db);
    await queue.createDraft(
      localUuid: 'offline-uuid',
      ownerUid: 'uid-1',
      photoRelPath: 'gems/offline-uuid/photo_1.jpg',
      photoBytes: 1024,
      fix: CapturedFix(
        lat: 27.7172,
        lng: 85.3240,
        accuracyM: 12,
        capturedAt: DateTime.utc(2026, 1, 1, 12),
        isMocked: false,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gemDatabaseProvider.overrideWith((ref) async => db),
          gemOwnerUidProvider.overrideWith((ref) => 'uid-1'),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MySubmissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The queue is shown even though no API call was made.
    expect(find.byType(MySubmissionsScreen), findsOneWidget);
    expect(find.textContaining('27.7172'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    final row = await queue.find('offline-uuid');
    expect(row, isNotNull);
    expect(row!.status, 'draft');
    expect(await queue.photosFor('offline-uuid'), hasLength(1));
  });
}
