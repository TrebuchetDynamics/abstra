import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/features/graph/knowledge_graph_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('derives mastery, due, availability, and filtered edges', () {
    final now = DateTime.utc(2026, 2, 1);
    const probability = Concept(
      id: 'probability',
      name: 'Probability',
      domains: ['probability'],
      difficulty: 1,
      summary: 'Reason under uncertainty.',
    );
    const baseRates = Concept(
      id: 'base_rates',
      name: 'Base Rates',
      domains: ['probability', 'statistics'],
      difficulty: 2,
      summary: 'Start with background frequency.',
    );
    const regression = Concept(
      id: 'regression_to_mean',
      name: 'Regression to the Mean',
      domains: ['statistics'],
      difficulty: 2,
      summary: 'Extremes often become less extreme.',
    );
    const relationships = [
      ConceptRelationship(
        sourceConceptId: 'base_rates',
        targetConceptId: 'probability',
        type: ConceptRelationshipType.requires,
      ),
      ConceptRelationship(
        sourceConceptId: 'regression_to_mean',
        targetConceptId: 'base_rates',
        type: ConceptRelationshipType.requires,
      ),
    ];
    final graph = KnowledgeGraphData.build(
      concepts: const [probability, baseRates, regression],
      relationships: relationships,
      masteries: [
        ConceptMastery(
          conceptId: 'probability',
          exposureCount: 12,
          recognitionScore: 0.9,
          discriminationScore: 0.9,
          applicationScore: 0.8,
          transferScore: 0.8,
          nextReviewAt: now.add(const Duration(days: 3)),
        ),
        ConceptMastery(
          conceptId: 'regression_to_mean',
          exposureCount: 3,
          recognitionScore: 0.6,
          nextReviewAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      now: now,
    );

    expect(graph.node('probability').status, KnowledgeNodeStatus.mastered);
    expect(graph.node('base_rates').status, KnowledgeNodeStatus.unseen);
    expect(graph.node('base_rates').isLocked, isFalse);
    expect(graph.node('regression_to_mean').status, KnowledgeNodeStatus.due);
    expect(graph.node('regression_to_mean').isLocked, isTrue);
    expect(graph.domains, containsAll(['probability', 'statistics']));

    final due = graph.filtered(status: KnowledgeNodeStatus.due);
    expect(due.nodes.single.concept.id, 'regression_to_mean');
    expect(due.relationships, isEmpty);

    final statistics = graph.filtered(domain: 'statistics');
    expect(
      statistics.nodes.map((node) => node.concept.id),
      containsAll(['base_rates', 'regression_to_mean']),
    );
    expect(statistics.relationships, hasLength(1));
  });
}
