import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/bundled_curriculum_bootstrapper.dart';
import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/core/repositories/concept_repository.dart';
import 'package:ergo/core/repositories/exercise_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../fixtures/overlay_sample.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentPack core;
  late ContentPack first;
  late DatabaseService database;
  late ConceptRepository concepts;
  late ExerciseRepository exercises;
  const id = 'abstraction_software_001';

  setUpAll(() async {
    sqfliteFfiInit();
    core = await BundledContentPackLoader(bundle: rootBundle)
        .load('assets/packs/core-reasoning');
    first =
        overlaySample(core, {ExerciseType.recognition, ExerciseType.contrast});
  });
  setUp(() async {
    database = DatabaseService();
    await database.init(
        path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(database.close);
    await database.installContentPack(first);
    concepts = ConceptRepository(database, locale: 'es');
    exercises = ExerciseRepository(database, locale: 'es');
  });

  test('localized reads leave a single English source and the same grading IDs',
      () async {
    expect(await database.db.query('concepts'), hasLength(3));
    expect(await database.db.query('exercises'), hasLength(2));
    expect((await database.getConceptOverlays('es')).keys,
        contains('abstraction'));
    expect(await database.getExerciseOverlays('en'), isEmpty);
    expect(
        (await concepts.getAll()).map((c) => c.name),
        unorderedEquals(
            ['Abstracción', 'Costo de oportunidad', 'Probabilidad']));
    final concept = (await concepts.getById('abstraction'))!;
    expect(concept.canonicalExample, contains('mapa del metro'));
    expect(concept.source.name, 'Abstraction');
    final item = (await exercises.getForConcept('abstraction')).single;
    expect(item.prompt, contains('enviarMensaje'));
    expect(item.choiceLabels[item.answers.single], concept.name);
    expect(item.choices, ['abstraction', 'probability', 'opportunity_cost']);
    expect(
        (await exercises.getAll()).map((e) => e.prompt), contains(item.prompt));
    expect((await exercises.getById(id))?.explanation, item.explanation);
    expect((await ConceptRepository(database).getById('abstraction'))?.name,
        'Abstraction');
    expect((await ExerciseRepository(database).getById(id))?.prompt,
        contains('sendMessage'));
  });

  test('a late overlay failure rolls back the whole pack and all progress',
      () async {
    final db = database.db;
    final next = overlaySample(
        core, {ExerciseType.ordering, ExerciseType.application},
        version: '2.0.0');
    await LearningEngine(database: database).submitReview(ReviewResponse(
        exerciseId: id,
        conceptId: 'abstraction',
        exerciseType: ExerciseType.recognition,
        domain: 'software_engineering',
        exerciseDifficulty: 1,
        correct: true,
        responseLatency: const Duration(seconds: 43),
        confidence: .75,
        reviewedAt: DateTime.utc(2026, 9, 1)));
    Future<Map<String, Object>> snapshot() async => {
          for (final table in [
            'content_packs',
            'concepts',
            'exercises',
            'exercise_concepts',
            'concept_translations',
            'exercise_translations',
            'concept_mastery',
            'review_history'
          ])
            table: await db.query(table, orderBy: 'rowid'),
        };
    final before = await snapshot();
    await db.execute('''
      CREATE TRIGGER interrupt_install BEFORE INSERT ON exercise_translations
      WHEN NEW.exercise_id = 'probability_application_001'
      BEGIN SELECT RAISE(ABORT, 'interrupted install'); END
    ''');
    await expectLater(
        database.installContentPack(next),
        throwsA(isA<DatabaseException>().having(
            (e) => e.toString(), 'reason', contains('interrupted install'))));
    expect(await snapshot(), before);
    expect(await database.getInstalledContentPackVersion('core_reasoning'),
        '1.0.0');
    expect((await exercises.getById(id))?.prompt, contains('enviarMensaje'));
    expect(await exercises.getById('probability_application_001'), isNull);

    await db.execute('DROP TRIGGER interrupt_install');
    await database.installContentPack(next);
    expect(await database.getInstalledContentPackVersion('core_reasoning'),
        '2.0.0');
    expect(await exercises.getById(id), isNull);
    expect((await exercises.getById('probability_application_001'))?.prompt,
        contains('inventario'));
    expect(await database.getActiveReviewHistory(), isEmpty);
    expect((await database.getReviewHistoryAll()).single.conceptName,
        'Abstraction');
    await database.installContentPack(
        overlaySample(core, {ExerciseType.recognition}, version: '3.0.0'));
    expect((await exercises.getById(id))?.prompt, contains('enviarMensaje'));
    expect((await database.getActiveReviewHistory()).single.exerciseId, id);
    expect((await database.getConceptMastery('abstraction'))?.exposureCount, 1);
  });

  test(
      'startup can open the previous edition after a failed update, then retry',
      () async {
    final bootstrapper = BundledCurriculumBootstrapper(
      database: database,
      loader: BundledContentPackLoader(bundle: rootBundle),
      packRoots: const ['assets/packs/core-reasoning'],
    );
    await database.db.execute('''
      CREATE TRIGGER interrupt_startup BEFORE INSERT ON exercise_translations
      BEGIN SELECT RAISE(ABORT, 'interrupted update'); END
    ''');
    await bootstrapper.ensureInstalled();
    expect(await database.getInstalledContentPackVersion('core_reasoning'),
        first.manifest.version);
    expect((await exercises.getById(id))?.prompt, contains('enviarMensaje'));
    expect(await exercises.getAll(), hasLength(2));
    await database.db.execute('DROP TRIGGER interrupt_startup');
    await bootstrapper.ensureInstalled();
    expect(await database.getInstalledContentPackVersion('core_reasoning'),
        core.manifest.version);
    expect(await database.getExercises(), hasLength(core.exercises.length));
    expect(await database.getExerciseOverlays('es'),
        hasLength(core.exerciseOverlays.length));
  });

  test('startup surfaces a failed clean install with no prior edition',
      () async {
    final fresh = DatabaseService();
    await fresh.init(
        path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
    addTearDown(fresh.close);
    await fresh.db.execute('''
      CREATE TRIGGER interrupt_first BEFORE INSERT ON concept_translations
      BEGIN SELECT RAISE(ABORT, 'failed first install'); END
    ''');
    final bootstrapper = BundledCurriculumBootstrapper(
      database: fresh,
      loader: BundledContentPackLoader(bundle: rootBundle),
      packRoots: const ['assets/packs/core-reasoning'],
    );
    await expectLater(
        bootstrapper.ensureInstalled(), throwsA(isA<DatabaseException>()));
    expect(
        await fresh.getInstalledContentPackVersion('core_reasoning'), isNull);
    expect(await fresh.getConcepts(), isEmpty);
    expect(await fresh.getExercises(), isEmpty);
  });

  test('missing and stale overlays fall back to source and log their IDs',
      () async {
    final messages = <String>[];
    final previous = debugPrint;
    debugPrint =
        (String? message, {int? wrapWidth}) => messages.add(message ?? '');
    addTearDown(() => debugPrint = previous);
    await database.db.delete('concept_translations',
        where: 'concept_id = ?', whereArgs: ['probability']);
    await database.db.update(
        'exercises', {'prompt': 'An updated English question'},
        where: 'id = ?', whereArgs: [id]);
    expect((await concepts.getById('probability'))?.name, 'Probability');
    expect(
        (await exercises.getById(id))?.prompt, 'An updated English question');
    expect(messages, contains(contains('Missing es overlay for probability')));
    expect(messages, contains(contains('Outdated es overlay for $id')));
  });
}
