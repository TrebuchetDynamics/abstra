import 'package:ergo/core/ui/abstra_mark.dart';
import 'package:ergo/features/splash/splash_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final testCase
      in <({String name, Future<bool> Function() read, String route})>[
    (
      name: 'failed preference read defaults to onboarding',
      read: () async => throw StateError('preference read failed'),
      route: 'onboarding',
    ),
    (
      name: 'stored true navigates to home',
      read: () async => true,
      route: 'home',
    ),
    (
      name: 'stored false navigates to onboarding',
      read: () async => false,
      route: 'onboarding',
    ),
  ]) {
    testWidgets(testCase.name, (tester) async {
      final router = GoRouter(
        initialLocation: '/splash',
        routes: [
          GoRoute(
            path: '/splash',
            builder: (_, __) => SplashScreen(
              readOnboardingComplete: testCase.read,
            ),
          ),
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (_, __) => const Scaffold(body: Text('Home destination')),
          ),
          GoRoute(
            path: '/onboarding',
            name: 'onboarding',
            builder: (_, __) =>
                const Scaffold(body: Text('Onboarding destination')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router));
      expect(find.byType(AbstraMark), findsOneWidget);
      expect(find.byType(Text), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.bySemanticsLabel('Abstra'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(
          find.text(
              '${testCase.route == 'home' ? 'Home' : 'Onboarding'} destination'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
