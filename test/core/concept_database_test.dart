import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<DatabaseService> openService() async {
    final service = DatabaseService();
    await service.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(service.close);
    return service;
  }

  test('initialization creates the concept graph tables', () async {
    final service = await openService();

    final tables = await service.db.query(
      'sqlite_master',
      columns: ['name'],
      where: 'type = ?',
      whereArgs: ['table'],
    );
    final tableNames = tables.map((row) => row['name']).toSet();

    expect(tableNames, containsAll(['concepts', 'concept_relationships']));
  });

  test('a concept round-trips through local storage', () async {
    final service = await openService();
    const concept = Concept(
      id: 'regression_to_mean',
      name: 'Regression to the Mean',
      domains: ['probability', 'statistics'],
      difficulty: 2,
      summary:
          'Extreme observations partly caused by noise tend to be followed by less extreme observations.',
      intuition: 'Luck rarely repeats at the same extreme.',
      canonicalExample: 'Top-performing stores move closer to average.',
      whyItHappens: 'Selection captures both signal and random variation.',
      commonMistake: 'Mistaking the change for a causal effect.',
      applications: ['business', 'medicine', 'sports'],
      tags: ['statistics', 'selection'],
    );

    await service.upsertConcept(concept);
    final stored = await service.getConcept(concept.id);

    expect(stored?.id, concept.id);
    expect(stored?.name, concept.name);
    expect(stored?.domains, concept.domains);
    expect(stored?.difficulty, concept.difficulty);
    expect(stored?.summary, concept.summary);
    expect(stored?.intuition, concept.intuition);
    expect(stored?.canonicalExample, concept.canonicalExample);
    expect(stored?.whyItHappens, concept.whyItHappens);
    expect(stored?.commonMistake, concept.commonMistake);
    expect(stored?.applications, concept.applications);
    expect(stored?.tags, concept.tags);
  });

  test('typed relationships round-trip through local storage', () async {
    final service = await openService();
    const probability = Concept(
      id: 'probability',
      name: 'Probability',
      domains: ['probability'],
      difficulty: 1,
      summary: 'A language for reasoning about uncertainty.',
    );
    const conditional = Concept(
      id: 'conditional_probability',
      name: 'Conditional Probability',
      domains: ['probability'],
      difficulty: 2,
      summary: 'Probability after accounting for known information.',
    );
    const relationship = ConceptRelationship(
      sourceConceptId: 'conditional_probability',
      targetConceptId: 'probability',
      type: ConceptRelationshipType.requires,
    );

    await service.upsertConcept(probability);
    await service.upsertConcept(conditional);
    await service.upsertConceptRelationship(relationship);

    final stored =
        await service.getConceptRelationshipsFrom('conditional_probability');
    expect(stored, hasLength(1));
    expect(stored.single.sourceConceptId, relationship.sourceConceptId);
    expect(stored.single.targetConceptId, relationship.targetConceptId);
    expect(stored.single.type, ConceptRelationshipType.requires);

    final fromEitherSide =
        await service.getConceptRelationshipsFor('probability');
    expect(fromEitherSide, hasLength(1));
    expect(fromEitherSide.single.sourceConceptId, 'conditional_probability');
    expect(fromEitherSide.single.targetConceptId, 'probability');
  });
}
