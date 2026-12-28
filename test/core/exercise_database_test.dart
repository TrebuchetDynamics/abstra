import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/exercise.dart';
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

  test('initialization creates the exercises table', () async {
    final service = await openService();

    final rows = await service.db.query(
      'sqlite_master',
      columns: ['name'],
      where: 'type = ? AND name = ?',
      whereArgs: ['table', 'exercises'],
    );

    expect(rows, hasLength(1));
  });

  test('an exercise round-trips without losing type-specific data', () async {
    final service = await openService();
    final exercise = Exercise(
      id: 'rt_mean_014',
      type: ExerciseType.recognition,
      primaryConceptIds: ['regression_to_mean'],
      secondaryConceptIds: ['selection_bias'],
      difficulty: 3,
      domains: ['business'],
      prompt:
          'A company rewards its five top stores. Next quarter they perform closer to average. Which abstraction matters most?',
      choices: [
        'regression_to_mean',
        'sunk_cost',
        'moral_hazard',
        'network_effect',
      ],
      answers: ['regression_to_mean'],
      explanation:
          'The stores were selected because their observed performance was extreme.',
      transferDomains: ['sports', 'medicine', 'investing'],
      payload: {'selection_basis': 'extreme_performance'},
    );

    await service.upsertExercise(exercise);
    final stored = await service.getExercise(exercise.id);

    expect(stored?.id, exercise.id);
    expect(stored?.type, ExerciseType.recognition);
    expect(stored?.primaryConceptIds, exercise.primaryConceptIds);
    expect(stored?.secondaryConceptIds, exercise.secondaryConceptIds);
    expect(stored?.difficulty, exercise.difficulty);
    expect(stored?.domains, exercise.domains);
    expect(stored?.prompt, exercise.prompt);
    expect(stored?.choices, exercise.choices);
    expect(stored?.answers, exercise.answers);
    expect(stored?.explanation, exercise.explanation);
    expect(stored?.transferDomains, exercise.transferDomains);
    expect(stored?.payload, exercise.payload);
  });

  test('exercises can be selected by the concept they train', () async {
    final service = await openService();
    final regressionExercise = Exercise(
      id: 'rt_mean_business',
      type: ExerciseType.recognition,
      primaryConceptIds: const ['regression_to_mean'],
      difficulty: 2,
      domains: const ['business'],
      prompt: 'Top stores perform closer to average next quarter.',
    );
    final opportunityCostExercise = Exercise(
      id: 'opportunity_cost_business',
      type: ExerciseType.application,
      primaryConceptIds: const ['opportunity_cost'],
      difficulty: 2,
      domains: const ['business'],
      prompt: 'Which alternative did the company give up?',
    );

    await service.upsertExercise(regressionExercise);
    await service.upsertExercise(opportunityCostExercise);

    final selected = await service.getExercisesForConcept('regression_to_mean');
    expect(selected.map((exercise) => exercise.id), ['rt_mean_business']);
  });
}
