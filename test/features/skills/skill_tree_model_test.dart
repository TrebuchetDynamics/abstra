import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/features/skills/skill_tree_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('orders prerequisite levels and recommends the most urgent skill', () {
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
          summary: 'Extremes often become less extreme.'),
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
          nextReviewAt: now.add(const Duration(days: 3)),
        ),
        ConceptMastery(
          conceptId: 'regression',
          exposureCount: 2,
          recognitionScore: 0.5,
          nextReviewAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
      now: now,
    );

    expect(tree.node('probability').level, 0);
    expect(tree.node('base_rates').level, 1);
    expect(tree.node('regression').level, 1);
    expect(tree.node('bayes').level, 2);
    expect(tree.node('probability').status, SkillProgressStatus.mastered);
    expect(tree.node('base_rates').status, SkillProgressStatus.available);
    expect(tree.node('regression').status, SkillProgressStatus.due);
    expect(tree.node('bayes').status, SkillProgressStatus.locked);
    expect(tree.node('bayes').prerequisiteIds, ['base_rates']);
    expect(tree.recommendedNode?.concept.id, 'regression');
    expect(tree.masteredCount, 1);
    expect(tree.levels.map((level) => level.index), [0, 1, 2]);
    expect(tree.domains, ['probability', 'statistics']);
  });
}
