import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/analytics/learning_analytics_providers.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/graph/knowledge_graph_providers.dart';
import 'package:ergo/features/practice/practice_providers.dart';
import 'package:ergo/features/search/universal_search_providers.dart';
import 'package:ergo/features/skills/skill_tree_providers.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Exercise _exercise(String id, String conceptId,
        {List<String> secondary = const [],
        List<String> choices = const ['yes', 'no']}) =>
    Exercise(
      id: id,
      type: ExerciseType.recognition,
      primaryConceptIds: [conceptId],
      secondaryConceptIds: secondary,
      difficulty: 1,
      domains: const ['logic'],
      prompt: 'Prompt $id',
      choices: choices,
      answers: [choices.first],
    );

ContentPack _edition(int version) {
  final full = version != 2;
  return ContentPack(
    manifest: ContentPackManifest(
        id: 'core_reasoning',
        name: 'Core',
        version: '$version',
        schemaVersion: 1),
    concepts: [
      if (full)
        Concept(
            id: 'prerequisite',
            name: version == 3 ? 'Renamed foundation' : 'Original foundation',
            domains: const ['logic'],
            difficulty: 1,
            summary: 'A concept that disappears.'),
      const Concept(
          id: 'advanced',
          name: 'Advanced',
          domains: ['logic'],
          difficulty: 2,
          summary: 'One more step.'),
    ],
    relationships: const [],
    exercises: [
      if (full) _exercise('removed', 'prerequisite'),
      if (full) _exercise('obsolete', 'advanced'),
      _exercise('kept', 'advanced'),
      _exercise('linked', 'advanced', secondary: ['prerequisite']),
      _exercise('distractor', 'advanced',
          choices: ['advanced', 'prerequisite']),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late DatabaseService service;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    service = DatabaseService();
    await service.init(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(service.close);
    await service.installContentPack(_edition(1));
    // Another pack still references a prerequisite dropped by the first one.
    await service.upsertConceptRelationship(const ConceptRelationship(
        sourceConceptId: 'advanced',
        targetConceptId: 'prerequisite',
        type: ConceptRelationshipType.requires,
        packId: 'connections'));
    final engine = LearningEngine(database: service);
    for (final id in ['removed', 'obsolete', 'kept']) {
      final exercise = (await service.getExercise(id))!;
      await engine.submitReview(ReviewResponse(
        exerciseId: id,
        conceptId: exercise.primaryConceptIds.single,
        exerciseType: exercise.type,
        domain: 'logic',
        exerciseDifficulty: 1,
        correct: id == 'kept',
        responseLatency: const Duration(seconds: 30),
        confidence: 0.75,
        reviewedAt: DateTime.utc(2025, 10, 5),
      ));
    }
  });

  test('retirement hides content and unlocks prerequisites throughout the app',
      () async {
    expect(await service.getConceptRelationships(), hasLength(1));
    await service.installContentPack(_edition(2));
    final container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(service),
    ]);
    addTearDown(container.dispose);
    expect(
        await container.read(conceptProvider('prerequisite').future), isNull);
    expect(
        (await container.read(conceptsProvider.future)).single.id, 'advanced');
    expect(await service.getExercise('obsolete'), isNull);
    expect(await service.getExercise('removed'), isNull);
    expect(await service.getExercisesForConcept('prerequisite'), isEmpty);
    expect((await container.read(exercisesProvider.future)).single.id, 'kept');
    expect(
        (await container
                .read(activeConceptExercisesProvider('advanced').future))
            .single
            .id,
        'kept');
    expect(
        (await container.read(dailySessionPlanProvider.future))
            .items
            .single
            .exercise
            .id,
        'kept');
    expect(
        (await service.getDueConceptMasteries(asOf: DateTime.utc(2030)))
            .single
            .conceptId,
        'advanced');
    final labels = await AppLocalizations.delegate.load(const Locale('en'));
    for (final query in ['foundation', 'obsolete', 'removed', 'distractor']) {
      expect(
          await container.read(
              universalSearchProvider((query: query, labels: labels)).future),
          isEmpty,
          reason: query);
    }
    expect(await service.getConceptRelationshipsFrom('advanced'), isEmpty);
    expect(await service.getConceptRelationshipsFor('prerequisite'), isEmpty);
    expect(await container.read(connectedConceptsProvider('advanced').future),
        isEmpty);
    final graph = await container.read(knowledgeGraphProvider.future);
    expect(graph.relationships, isEmpty);
    expect(graph.nodes.single.concept.id, 'advanced');
    expect(graph.nodes.single.isLocked, isFalse);
    final skill = (await container.read(skillTreeProvider.future)).nodes.single;
    expect(skill.concept.id, 'advanced');
    expect(skill.prerequisiteIds, isEmpty);
    expect(skill.isLocked, isFalse);
    final totals = await container.read(learningAnalyticsProvider.future);
    expect(totals.totalConcepts, 1);
    expect(totals.conceptsEncountered, 1);
    expect(totals.totalReviews, 1);
    expect(totals.accuracy, 1);
    expect((await container.read(reviewRepositoryProvider).getAll()),
        hasLength(3));
  });

  test('retired IDs keep names, mastery and reviews and reactivate in place',
      () async {
    final history = await service.db.query('review_history');
    final mastery = await service.db.query('concept_mastery');
    for (final version in [2, 3]) {
      await service.installContentPack(_edition(version));
      expect(await service.db.query('review_history'), history);
      expect(await service.db.query('concept_mastery'), mastery);
      expect(
          (await service.getConceptMastery('prerequisite'))?.exposureCount, 1);
      expect(
          (await service.getReviewHistory('prerequisite')).single.conceptName,
          'Original foundation');
      expect(await service.db.query('concepts'), hasLength(2));
      expect(await service.db.query('exercises'), hasLength(5));
    }
    expect(
        (await service.getConcept('prerequisite'))?.name, 'Renamed foundation');
    expect(await service.getExercises(), hasLength(5));
    expect(await service.getExercisesForConcept('prerequisite'), hasLength(2));
    expect(await service.getConceptRelationships(), hasLength(1));
    expect(await service.getActiveReviewHistory(), hasLength(3));
    expect(await service.getConceptMasteries(), hasLength(2));
  });
}
