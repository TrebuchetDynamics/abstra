import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/concepts/concept_page.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('presents a concept as a reusable mental handle', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const concept = Concept(
      id: 'regression_to_mean',
      name: 'Regression to the Mean',
      domains: ['probability', 'statistics'],
      difficulty: 2,
      summary: 'Extreme noisy observations tend to become less extreme.',
      intuition: 'Exceptional measurements combine signal with luck.',
      canonicalExample: 'Top stores often move closer to average next quarter.',
      whyItHappens: 'The unusually favorable noise rarely repeats exactly.',
      commonMistake: 'Mistaking the change for a causal effect.',
      applications: ['sports', 'medicine', 'business'],
    );
    const selectionBias = Concept(
      id: 'selection_bias',
      name: 'Selection Bias',
      domains: ['statistics'],
      difficulty: 2,
      summary: 'Selection changes what can be observed.',
    );
    const relationship = ConceptRelationship(
      sourceConceptId: 'regression_to_mean',
      targetConceptId: 'selection_bias',
      type: ConceptRelationshipType.relatedTo,
    );
    const mastery = ConceptMastery(
      conceptId: 'regression_to_mean',
      exposureCount: 8,
      recognitionScore: 0.8,
      discriminationScore: 0.6,
      applicationScore: 0.4,
      transferScore: 0.2,
    );
    final exercises = [
      Exercise(
        id: 'regression_sports_001',
        type: ExerciseType.recognition,
        primaryConceptIds: const ['regression_to_mean'],
        difficulty: 2,
        domains: const ['sports'],
        prompt: 'A player moves closer to average.',
      ),
    ];

    final router = GoRouter(
      initialLocation: '/concept/regression_to_mean',
      routes: [
        GoRoute(
          path: '/concept/:id',
          name: 'concept',
          builder: (context, state) =>
              state.pathParameters['id'] == 'regression_to_mean'
                  ? const ConceptPage(conceptId: 'regression_to_mean')
                  : Scaffold(
                      body: Text('Opened ${state.pathParameters['id']}'),
                    ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conceptProvider.overrideWith((ref, id) async => concept),
          conceptMasteryProvider.overrideWith((ref, id) async => mastery),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => exercises,
          ),
          connectedConceptsProvider.overrideWith(
            (ref, id) async => [
              const ConnectedConcept(
                originConceptId: 'regression_to_mean',
                concept: selectionBias,
                relationship: relationship,
              ),
            ],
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

    expect(find.text('Regression to the Mean'), findsWidgets);
    expect(find.text('Mastery 50%'), findsOneWidget);
    expect(find.text('MASTERY'), findsOneWidget);
    expect(find.text('Recognition 80%'), findsOneWidget);
    expect(find.text('Transfer 20%'), findsOneWidget);
    expect(find.text('ONE-LINE HANDLE'), findsOneWidget);
    expect(find.text('INTUITION'), findsOneWidget);
    expect(find.text('COMMON MISTAKE'), findsOneWidget);
    expect(find.text('CONNECTED CONCEPTS'), findsOneWidget);
    expect(find.text('Selection Bias'), findsOneWidget);
    expect(find.text('Related to'), findsOneWidget);
    expect(find.text('Practice · 1 exercise'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Selection Bias'));
    await tester.tap(find.text('Selection Bias'));
    await tester.pumpAndSettle();
    expect(find.text('Opened selection_bias'), findsOneWidget);
  });
}
