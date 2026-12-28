import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/daily/daily_session_planner.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/daily/daily_session_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('summarizes and starts an adaptive daily session',
      (tester) async {
    const concept = Concept(
      id: 'a',
      name: 'Opportunity Cost',
      domains: ['economics'],
      difficulty: 1,
      summary: 'Foregone alternatives matter.',
    );
    final plan = DailySessionPlan([
      DailySessionItem(
        kind: DailyActivityKind.newConcept,
        concept: concept,
        exercise: _exercise('new', ExerciseType.recognition, 'business'),
      ),
      DailySessionItem(
        kind: DailyActivityKind.transfer,
        concept: concept,
        exercise: _exercise('transfer', ExerciseType.transfer, 'medicine'),
      ),
      DailySessionItem(
        kind: DailyActivityKind.contrast,
        concept: concept,
        exercise: _exercise('contrast', ExerciseType.contrast, 'policy'),
      ),
    ]);
    final router = GoRouter(
      initialLocation: '/daily',
      routes: [
        GoRoute(path: '/daily', builder: (_, __) => const DailySessionScreen()),
        GoRoute(
          path: '/daily/practice',
          name: 'daily-practice',
          builder: (_, __) => const Scaffold(
            body: Text('Opened daily practice'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dailySessionPlanProvider.overrideWith((ref) async => plan),
        ],
        child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ABSTRA DAILY'), findsOneWidget);
    expect(find.text('3 activities'), findsOneWidget);
    expect(find.text('1 new concept'), findsOneWidget);
    expect(find.text('1 transfer problem'), findsOneWidget);
    expect(find.text('1 contrast problem'), findsOneWidget);
    expect(find.text('Business · Opportunity Cost'), findsOneWidget);
    expect(find.text('Medicine · Opportunity Cost'), findsOneWidget);
    expect(find.text('Policy · Opportunity Cost'), findsOneWidget);

    await tester.ensureVisible(find.text('Begin daily session'));
    await tester.tap(find.text('Begin daily session'));
    await tester.pumpAndSettle();
    expect(find.text('Opened daily practice'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Exercise _exercise(String id, ExerciseType type, String domain) {
  return Exercise(
    id: id,
    type: type,
    primaryConceptIds: const ['a'],
    difficulty: 1,
    domains: [domain],
    prompt: id,
    choices: const ['yes', 'no'],
    answers: const ['yes'],
  );
}
