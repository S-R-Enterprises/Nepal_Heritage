import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:nepal_heritage/features/gems/presentation/gem_navigation.dart';

GoRouter _router({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/gems',
      builder: (context, state) =>
          const Scaffold(body: Center(child: Text('hidden gems dashboard'))),
    ),
    GoRoute(
      path: '/details',
      builder: (context, state) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => exitGemFlow(context),
            child: const Text('leave flow'),
          ),
        ),
      ),
    ),
  ],
);

void main() {
  testWidgets('exitGemFlow returns to the previous screen when one exists', (
    tester,
  ) async {
    final router = _router(initialLocation: '/gems');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.push('/details');
    await tester.pumpAndSettle();
    expect(find.text('leave flow'), findsOneWidget);

    await tester.tap(find.text('leave flow'));
    await tester.pumpAndSettle();

    expect(find.text('hidden gems dashboard'), findsOneWidget);
  });

  testWidgets('exitGemFlow falls back to /gems for deep links', (tester) async {
    final router = _router(initialLocation: '/details');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.tap(find.text('leave flow'));
    await tester.pumpAndSettle();

    expect(find.text('hidden gems dashboard'), findsOneWidget);
  });
}
