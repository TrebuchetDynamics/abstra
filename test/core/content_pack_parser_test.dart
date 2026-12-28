import 'package:ergo/core/content/content_pack_parser.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a versioned content pack into domain models', () {
    const manifest = '''
id: core_reasoning
name: Core Reasoning
version: 1.0.0
schema_version: 1
locale: en
''';
    const concepts = '''
concepts:
  - id: regression_to_mean
    name: Regression to the Mean
    domains: [probability, statistics]
    difficulty: 2
    summary: Extreme observations partly caused by noise tend to become less extreme.
    intuition: Luck rarely repeats at the same extreme.
    canonical_example: Top stores move closer to average next quarter.
    why_it_happens: Selection captures signal and random variation.
    common_mistake: Mistaking the change for a causal effect.
    applications: [business, medicine, sports]
    tags: [statistics, selection]
  - id: probability
    name: Probability
    domains: [probability]
    difficulty: 1
    summary: A language for uncertainty.
''';
    const relationships = '''
relationships:
  - source: regression_to_mean
    target: probability
    type: REQUIRES
''';
    const exercises = '''
exercises:
  - id: rt_mean_business
    type: recognition
    concepts:
      primary: [regression_to_mean]
      secondary: [probability]
    difficulty: 3
    domains: [business]
    prompt: Top stores perform closer to average next quarter. Which abstraction matters most?
    choices: [regression_to_mean, sunk_cost, moral_hazard]
    answer: [regression_to_mean]
    explanation: The stores were selected for extreme observed performance.
    transfer_domains: [sports, medicine]
    payload:
      selection_basis: extreme_performance
''';

    final pack = const ContentPackParser().parse(
      manifestYaml: manifest,
      conceptsYaml: concepts,
      relationshipsYaml: relationships,
      exerciseYamls: const [exercises],
    );

    expect(pack.manifest.id, 'core_reasoning');
    expect(pack.manifest.version, '1.0.0');
    expect(pack.manifest.schemaVersion, 1);
    expect(pack.concepts, hasLength(2));
    expect(pack.concepts.first.packId, 'core_reasoning');
    expect(pack.relationships.single.type, ConceptRelationshipType.requires);
    expect(pack.relationships.single.packId, 'core_reasoning');
    expect(pack.exercises.single.type, ExerciseType.recognition);
    expect(pack.exercises.single.primaryConceptIds, ['regression_to_mean']);
    expect(pack.exercises.single.payload['selection_basis'],
        'extreme_performance');
    expect(pack.exercises.single.packId, 'core_reasoning');
  });
}
