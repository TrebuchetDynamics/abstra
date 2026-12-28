import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/features/skills/skill_tree_model.dart';
import 'package:ergo/features/skills/skill_tree_providers.dart';
import 'package:ergo/features/skills/skill_tree_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('shows recommended progression and prerequisite states',
      (tester) async {
    final now = DateTime.utc(2026, 3, 1);
    const concepts = [
      Concept(
          id: 'probability',
          name: 'Probability',
          domains: ['probability'],
          difficulty: 1,
          summary: 'Reason under uncertainty.'),
      Concept(
          id: 'base_rates',
          name: 'Base Rates',
          domains: ['probability'],
          difficulty: 2,
          summary: 'Begin with background frequency.'),
      Concept(
          id: 'regression',
          name: 'Regression',
          domains: ['statistics'],
          difficulty: 2,
          summary: 'Extremes become less extreme.'),
      Concept(
          id: 'bayes',
          name: 'Bayesian Updating',
          domains: ['probability'],
          difficulty: 3,
          summary: 'Revise beliefs with evidence.'),
    ];
    const relationships = [
      ConceptRelationship(
          sourceConceptId: 'base_rates',
          targetConceptId: 'probability',
          type: ConceptRelationshipType.requires),
      ConceptRelationship(
          sourceConceptId: 'regression',
          targetConceptId: 'probability',
          type: ConceptRelationshipType.requires),
      ConceptRelationship(
          sourceConceptId: 'bayes',
          targetConceptId: 'base_rates',
          type: ConceptRelationshipType.requires),
    ];
    final tree = SkillTreeData.build(
      concepts: concepts,
      relationships: relationships,
      masteries: [
        ConceptMastery(
          conceptId: 'probability',
          exposureCount: 8,
          recognitionScore: 0.9,
          discriminationScore: 0.9,
          applicationScore: 0.9,
          transferScore: 0.9,
          nextReviewAt: now.add(const Duration(days: 2)),
        ),
        ConceptMastery(
          conceptId: 'regression',
          exposureCount: 2,
          nextReviewAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      now: now,
    );
    final router = GoRouter(
      initialLocation: '/skills',
      routes: [
        GoRoute(path: '/skills', builder: (_, __) => const SkillTreeScreen()),
        GoRoute(
          path: '/concept/:id',
          name: 'concept',
          builder: (_, state) => Scaffold(
            body: Text('Opened ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [skillTreeProvider.overrideWith((ref) async => tree)],
        child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SKILL TREE'), findsOneWidget);
    expect(find.text('1 of 4 mastered'), findsOneWidget);
    expect(find.text('Recommended next'), findsOneWidget);
    expect(find.text('Review due'), findsWidgets);
    expect(find.text('Needs Base Rates'), findsOneWidget);
    expect(find.byKey(const Key('skill-tree-level-2')), findsOneWidget);
    expect(find.byKey(const Key('recommended-skill-action')), findsOneWidget);

    await tester.tap(find.byKey(const Key('recommended-skill-action')));
    await tester.pumpAndSettle();
    expect(find.text('Opened regression'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
