import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/search/universal_search_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const regression = Concept(
    id: 'regression_to_mean',
    name: 'Regression to the Mean',
    domains: ['statistics'],
    difficulty: 2,
    summary: 'Extreme noisy observations tend to become less extreme.',
    applications: ['medicine', 'sports'],
    tags: ['selection'],
  );
  const meanReversion = Concept(
    id: 'mean_reversion',
    name: 'Mean Reversion',
    domains: ['finance'],
    difficulty: 3,
    summary: 'A process moves toward a long-run level.',
  );
  const opportunityCost = Concept(
    id: 'opportunity_cost',
    name: 'Opportunity Cost',
    domains: ['economics'],
    difficulty: 1,
    summary: 'The value of the best foregone alternative.',
  );
  const relationship = ConceptRelationship(
    sourceConceptId: 'regression_to_mean',
    targetConceptId: 'mean_reversion',
    type: ConceptRelationshipType.oftenConfusedWith,
  );
  final exercise = Exercise(
    id: 'stores_001',
    type: ExerciseType.recognition,
    primaryConceptIds: const ['regression_to_mean'],
    difficulty: 2,
    domains: const ['business'],
    prompt: 'Top stores perform closer to average next quarter. What applies?',
    choices: const ['regression_to_mean', 'opportunity_cost'],
    answers: const ['regression_to_mean'],
  );

  test('search folds case and both forms of Spanish accents', () {
    const concept = Concept(
      id: 'sample',
      name: 'Lógica',
      domains: ['language'],
      difficulty: 1,
      summary: 'Señal de ambigüedad',
    );
    for (final query in ['logica', 'LO\u0301GICA', 'SeNaL', 'AMBIGUEDAD']) {
      final results = const UniversalSearchEngine().search(
        query: query,
        concepts: const [concept],
        relationships: const [],
        exercises: const [],
      );
      expect(results.single.concept, concept, reason: query);
    }
  });

  test('returns direct concepts, graph neighbors, and associated exercises',
      () {
    final results = const UniversalSearchEngine().search(
      query: 'regression',
      concepts: const [regression, meanReversion, opportunityCost],
      relationships: const [relationship],
      exercises: [exercise],
    );

    expect(results.first.kind, UniversalSearchResultKind.concept);
    expect(results.first.concept.id, 'regression_to_mean');
    expect(
      results.any((result) =>
          result.kind == UniversalSearchResultKind.relatedConcept &&
          result.concept.id == 'mean_reversion'),
      isTrue,
    );
    expect(
      results.any((result) =>
          result.kind == UniversalSearchResultKind.exercise &&
          result.exercise?.id == 'stores_001'),
      isTrue,
    );
  });

  test('matches normalized content terms and ignores blank queries', () {
    const engine = UniversalSearchEngine();
    final results = engine.search(
      query: 'best foregone',
      concepts: const [regression, meanReversion, opportunityCost],
      relationships: const [relationship],
      exercises: [exercise],
    );

    expect(results.single.concept.id, 'opportunity_cost');
    expect(
      engine.search(
        query: '   ',
        concepts: const [regression],
        relationships: const [],
        exercises: const [],
      ),
      isEmpty,
    );
  });
}
