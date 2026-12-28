import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/features/graph/knowledge_graph_model.dart';
import 'package:ergo/features/graph/knowledge_graph_providers.dart';
import 'package:ergo/features/graph/knowledge_graph_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('filters, zooms, and provides an accessible graph list',
      (tester) async {
    final now = DateTime.utc(2026, 2, 1);
    const concepts = [
      Concept(
        id: 'probability',
        name: 'Probability',
        domains: ['probability'],
        difficulty: 1,
        summary: 'Reason under uncertainty.',
      ),
      Concept(
        id: 'base_rates',
        name: 'Base Rates',
        domains: ['probability'],
        difficulty: 2,
        summary: 'Start with background frequency.',
      ),
      Concept(
        id: 'regression_to_mean',
        name: 'Regression to the Mean',
        domains: ['statistics'],
        difficulty: 2,
        summary: 'Extremes often become less extreme.',
      ),
    ];
    const relationships = [
      ConceptRelationship(
        sourceConceptId: 'base_rates',
        targetConceptId: 'probability',
        type: ConceptRelationshipType.requires,
      ),
      ConceptRelationship(
        sourceConceptId: 'regression_to_mean',
        targetConceptId: 'probability',
        type: ConceptRelationshipType.relatedTo,
      ),
    ];
    final graph = KnowledgeGraphData.build(
      concepts: concepts,
      relationships: relationships,
      masteries: [
        ConceptMastery(
          conceptId: 'probability',
          exposureCount: 10,
          recognitionScore: 0.9,
          discriminationScore: 0.9,
          applicationScore: 0.9,
          transferScore: 0.9,
          nextReviewAt: now.add(const Duration(days: 2)),
        ),
        ConceptMastery(
          conceptId: 'regression_to_mean',
          exposureCount: 3,
          nextReviewAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      now: now,
    );
    final router = GoRouter(
      initialLocation: '/graph',
      routes: [
        GoRoute(
            path: '/graph', builder: (_, __) => const KnowledgeGraphScreen()),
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
        overrides: [
          knowledgeGraphProvider.overrideWith((ref) async => graph),
        ],
        child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KNOWLEDGE GRAPH'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('3 concepts · 2 connections'), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    expect(find.byTooltip('Zoom out'), findsOneWidget);
    expect(find.byTooltip('Reset view'), findsOneWidget);
    expect(find.text('Requires'), findsOneWidget);

    await tester.tap(find.text('Due'));
    await tester.pump();
    expect(find.text('1 concept · 0 connections'), findsOneWidget);
    expect(find.text('Regression to the Mean'), findsOneWidget);
    expect(find.text('Probability'), findsNothing);

    await tester.tap(find.text('List'));
    await tester.pump();
    expect(find.byKey(const Key('knowledge-graph-list')), findsOneWidget);
    await tester.tap(find.text('Regression to the Mean'));
    await tester.pumpAndSettle();
    expect(find.text('Opened regression_to_mean'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
