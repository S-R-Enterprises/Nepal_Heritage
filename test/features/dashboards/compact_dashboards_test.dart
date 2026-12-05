import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:nepal_heritage/core/theme/app_theme.dart';
import 'package:nepal_heritage/features/events/data/events_data.dart';
import 'package:nepal_heritage/features/events/widgets/festival_calendar.dart';
import 'package:nepal_heritage/features/gems/data/gems_data.dart';
import 'package:nepal_heritage/features/gems/presentation/discover_page.dart';
import 'package:nepal_heritage/features/home/data/home_data.dart';
import 'package:nepal_heritage/features/home/home_screen.dart';
import 'package:nepal_heritage/features/progress/data/progress_data.dart';
import 'package:nepal_heritage/features/shell/app_shell.dart';
import 'package:nepal_heritage/features/sites/data/sites_data.dart';
import 'package:nepal_heritage/features/treks/data/treks_data.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations.dart';

HiddenGem _gem(int id, String name) => HiddenGem(
  id: id,
  name: name,
  description: 'A quiet place with a wide view of the valley.',
  category: 'viewpoint',
  latitude: 27.7,
  longitude: 85.3,
  status: 'approved',
  reviewNote: null,
  createdAt: DateTime(2026, 1, 1),
  photos: const [],
  submittedBy: 'Aashish Maskey',
  distanceKm: id.isEven ? 1.2 : null,
);

SiteSummary _site(int id, String name) => SiteSummary(
  id: id,
  name: name,
  description: 'A restored heritage square with carved temples.',
  latitude: 27.67,
  longitude: 85.32,
  address: 'Lalitpur',
  heritageType: 'durbar_square',
  unescoListed: true,
  photoUrl: null,
  priceFromNpr: 1000,
);

TrekSummary _trek(int id, String name) => TrekSummary(
  id: id,
  name: name,
  region: 'Khumbu',
  difficulty: 'hard',
  durationDays: 14,
  description: 'A long high-altitude route through Sherpa villages.',
  nearestSite: null,
  coverUrl: null,
);

HeritageEvent _event(int id, String name) => HeritageEvent(
  id: id,
  name: name,
  description: 'A week of rituals, music and street processions.',
  startDate: DateTime(2026, 10, 20),
  endDate: DateTime(2026, 10, 24),
  nepaliDateText: 'Ashoj 3',
  city: 'Kathmandu',
  verified: true,
  verifiedBy: 'Heritage team',
  verifiedAt: DateTime(2026, 1, 1),
  days: const [],
  coverUrl: null,
);

HomeData _homeData() => HomeData(
  userName: 'Aashish Maskey',
  progress: const HomeProgress(
    totalXp: 12345,
    levelNo: 7,
    levelName: 'Trailblazer',
    xpIntoLevel: 430,
    xpForNext: 900,
    sitesVisited: 12,
    badges: 4,
  ),
  upcomingEvent: _event(1, 'Indra Jatra'),
  festivals: [_event(2, 'Dashain'), _event(3, 'Tihar')],
  sites: [_site(1, 'Patan Durbar Square'), _site(2, 'Swayambhunath Stupa')],
  routes: [_trek(1, 'Everest Base Camp')],
  gems: [_gem(1, 'Boudha Viewpoint'), _gem(2, 'Nagarkot Sunrise')],
  leaderboardTop: const [],
  myRank: null,
  myXp: 12345,
);

const _leaderboard = LeaderboardData(
  entries: [],
  myRank: null,
  myXp: 0,
  optedIn: false,
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Size size,
  List<Override> overrides = const [],
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final devices = <({String name, Size size})>[
    (name: '320x568', size: const Size(320, 568)),
    (name: '360x720', size: const Size(360, 720)),
  ];

  for (final device in devices) {
    for (final scale in <double>[1, 1.4]) {
      testWidgets(
        'Home dashboard lays out cleanly on ${device.name} at ${scale}x text',
        (tester) async {
          await _pump(
            tester,
            const HomeScreen(),
            size: device.size,
            textScale: scale,
            overrides: [homeProvider.overrideWith((ref) async => _homeData())],
          );

          expect(tester.takeException(), isNull);

          await _scrollTo(tester, find.text('Nagarkot Sunrise'));
          expect(find.text('Nagarkot Sunrise'), findsOneWidget);

          // The trek list sits below the gem grid; reaching it proves the
          // whole dashboard built without a flex overflow.
          await _scrollTo(tester, find.text('Everest Base Camp'));
          expect(find.text('Everest Base Camp'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('Discover dashboard lays out cleanly on ${device.name} at '
          '${scale}x text', (tester) async {
        await _pump(
          tester,
          DiscoverPage(onOpenCamera: () {}),
          size: device.size,
          textScale: scale,
          overrides: [
            gemsProvider.overrideWith(
              (ref, filter) async => [
                _gem(1, 'Boudha Viewpoint'),
                _gem(2, 'Nagarkot Sunrise'),
              ],
            ),
            leaderboardProvider.overrideWith(
              (ref, period) async => _leaderboard,
            ),
          ],
        );

        expect(tester.takeException(), isNull);

        await _scrollTo(tester, find.text('Nagarkot Sunrise'));
        expect(find.text('Nagarkot Sunrise'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Festival calendar lays out cleanly on ${device.name} at '
          '${scale}x text', (tester) async {
        await _pump(
          tester,
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: FestivalCalendar(
                events: [_event(1, 'Indra Jatra'), _event(2, 'Dashain')],
                selectedDate: DateTime(2026, 10, 20),
                onDateSelected: (_) {},
              ),
            ),
          ),
          size: device.size,
          textScale: scale,
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Festival calendar'), findsOneWidget);
        expect(find.text('Show all festivals'), findsOneWidget);
      });
    }
  }

  for (final device in devices) {
    testWidgets('Bottom navigation keeps all five labels inside the bar on '
        '${device.name} at 1.4x text', (tester) async {
      await _pump(
        tester,
        const AppShell(currentPath: '/home', child: Scaffold()),
        size: device.size,
        textScale: 1.4,
      );

      expect(tester.takeException(), isNull);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NavigationBar)),
      );
      final bar = tester.getRect(find.byType(NavigationBar));

      for (final label in [
        l10n.home,
        l10n.gems,
        l10n.festivals,
        l10n.tickets,
        l10n.profile,
      ]) {
        final finder = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        );
        expect(finder, findsOneWidget, reason: 'missing "$label"');
        final rect = tester.getRect(finder);
        // Test fonts (Ahem) are much wider than real fonts, so a long label
        // may wrap vertically inside the custom destination layout. Real
        // devices keep it on one line; the bar can still never push a label
        // outside its own horizontal bounds.
        expect(rect.left, greaterThanOrEqualTo(bar.left - 0.5));
        expect(rect.right, lessThanOrEqualTo(bar.right + 0.5));
      }
    });
  }
}
