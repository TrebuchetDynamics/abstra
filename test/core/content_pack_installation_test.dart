import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('installs a versioned content pack as one queryable graph', () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    final pack = ContentPack(
      manifest: const ContentPackManifest(
        id: 'core_reasoning',
        name: 'Core Reasoning',
        version: '1.0.0',
        schemaVersion: 1,
      ),
      concepts: [
        const Concept(
          id: 'probability',
          name: 'Probability',
          domains: ['probability'],
          difficulty: 1,
          summary: 'A language for uncertainty.',
        ),
        const Concept(
          id: 'regression_to_mean',
          name: 'Regression to the Mean',
          domains: ['probability', 'statistics'],
          difficulty: 2,
          summary: 'Extreme noisy observations tend to become less extreme.',
        ),
      ],
      relationships: [
        const ConceptRelationship(
          sourceConceptId: 'regression_to_mean',
          targetConceptId: 'probability',
          type: ConceptRelationshipType.requires,
        ),
      ],
      exercises: [
        Exercise(
          id: 'rt_mean_business',
          type: ExerciseType.recognition,
          primaryConceptIds: ['regression_to_mean'],
          difficulty: 2,
          domains: ['business'],
          prompt: 'Top stores move closer to average next quarter.',
        ),
      ],
    );

    await database.installContentPack(pack);

    expect((await database.getConcept('regression_to_mean'))?.name,
        'Regression to the Mean');
    expect(
      await database.getConceptRelationshipsFrom('regression_to_mean'),
      hasLength(1),
    );
    expect(
      await database.getExercisesForConcept('regression_to_mean'),
      hasLength(1),
    );
    expect(
      await database.getInstalledContentPackVersion('core_reasoning'),
      '1.0.0',
    );
  });
}
