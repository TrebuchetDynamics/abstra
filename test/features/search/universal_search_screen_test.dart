import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/search/universal_search_engine.dart';
import 'package:ergo/features/search/universal_search_providers.dart';
import 'package:ergo/features/search/universal_search_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('searches concepts, graph neighbors, and exercises',
      (tester) async {
    const regression = Concept(
      id: 'regression_to_mean',
      name: 'Regression to the Mean',
      domains: ['statistics'],
      difficulty: 2,
      summary: 'Extreme observations often move closer to average.',
    );
    const meanReversion = Concept(
      id: 'mean_reversion',
      name: 'Mean Reversion',
      domains: ['finance'],
      difficulty: 3,
      summary: 'A process moves toward a long-run level.',
    );
    const relationship = ConceptRelationship(
      sourceConceptId: 'regression_to_mean',
      targetConceptId: 'mean_reversion',
      type: ConceptRelationshipType.oftenConfusedWith,
    );
    final exercise = Exercise(
      id: 'stores',
      type: ExerciseType.transfer,
      primaryConceptIds: const ['regression_to_mean'],
      difficulty: 2,
      domains: const ['business'],
      prompt: 'Top stores perform closer to average next quarter.',
    );
    final results = [
      const UniversalSearchResult(
        kind: UniversalSearchResultKind.concept,
        concept: regression,
        score: 100,
      ),
      const UniversalSearchResult(
        kind: UniversalSearchResultKind.relatedConcept,
        concept: meanReversion,
        relationship: relationship,
        score: 40,
      ),
      UniversalSearchResult(
        kind: UniversalSearchResultKind.exercise,
        concept: regression,
        exercise: exercise,
        score: 30,
      ),
    ];
    final router = GoRouter(
      initialLocation: '/search',
      routes: [
        GoRoute(
            path: '/search', builder: (_, __) => const UniversalSearchScreen()),
        GoRoute(
          path: '/concept/:id',
          name: 'concept',
          builder: (_, state) => Scaffold(
            body: Text('Opened concept ${state.pathParameters['id']}'),
          ),
        ),
        GoRoute(
          path: '/practice/:conceptId',
          name: 'practice',
          builder: (_, state) => Scaffold(
            body: Text('Opened practice ${state.pathParameters['conceptId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          universalSearchProvider.overrideWith(
            (ref, request) async =>
                request.query == 'regression' ? results : const [],
          ),
        ],
        child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search your offline library'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'regression');
    await tester.pumpAndSettle();

    expect(find.text('Regression to the Mean'), findsWidgets);
    expect(find.text('Mean Reversion'), findsOneWidget);
    expect(find.text('Related concept'), findsOneWidget);
    expect(find.text('Exercise · Transfer'), findsOneWidget);
    expect(
      find.text('Top stores perform closer to average next quarter.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Mean Reversion'));
    await tester.pumpAndSettle();
    expect(find.text('Opened concept mean_reversion'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
