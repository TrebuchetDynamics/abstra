import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/practice/practice_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('requires confidence, reveals feedback, and persists mastery', () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    const concept = Concept(
      id: 'base_rates',
      name: 'Base Rates',
      domains: ['probability'],
      difficulty: 2,
      summary: 'Start with prevalence.',
    );
    final exercise = Exercise(
      id: 'base_rates_medicine_001',
      type: ExerciseType.recognition,
      primaryConceptIds: const ['base_rates'],
      difficulty: 2,
      domains: const ['medicine'],
      prompt: 'What matters before interpreting a rare-disease test?',
      choices: const ['base_rates', 'selection_bias'],
      answers: const ['base_rates'],
      explanation: 'Prevalence supplies the prior odds.',
    );
    await database.upsertConcept(concept);
    await database.upsertExercise(exercise);
    final startedAt = DateTime.utc(2026, 1, 1, 12);
    var now = startedAt;
    String? refreshedConceptId;
    final controller = PracticeSessionController(
      exercises: [exercise],
      learningEngine: LearningEngine(database: database),
      now: () => now,
      shuffleChoices: (choices) => choices.sort((a, b) => b.compareTo(a)),
      onReviewSaved: (conceptId) => refreshedConceptId = conceptId,
    );
    addTearDown(controller.dispose);

    expect(controller.state.presentedChoices, ['selection_bias', 'base_rates']);
    controller.selectChoice('base_rates');
    expect(controller.state.canSubmit, isFalse);
    controller.setConfidence(0.75);
    expect(controller.state.canSubmit, isTrue);
    now = startedAt.add(const Duration(seconds: 8));

    await controller.submit();

    expect(controller.state.answerRevealed, isTrue);
    expect(controller.state.wasCorrect, isTrue);
    expect(refreshedConceptId, 'base_rates');
    final mastery = await database.getConceptMastery('base_rates');
    expect(mastery?.exposureCount, 1);
    expect(mastery?.confidenceObservationCount, 1);
    expect((await database.getReviewHistory('base_rates')).single.confidence,
        0.75);

    controller.next();
    expect(controller.state.completed, isTrue);
    expect(controller.state.correctCount, 1);
  });

  test('generation waits for learner self-assessment before saving', () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    const concept = Concept(
      id: 'abstraction',
      name: 'Abstraction',
      domains: ['logic'],
      difficulty: 1,
      summary: 'Compress recurring structure.',
    );
    final exercise = Exercise(
      id: 'abstraction_generation_001',
      type: ExerciseType.generation,
      primaryConceptIds: ['abstraction'],
      difficulty: 2,
      domains: ['software'],
      prompt: 'Create a useful abstraction from a repeated workflow.',
      explanation:
          'A strong answer names the recurring structure and what details it hides.',
    );
    await database.upsertConcept(concept);
    await database.upsertExercise(exercise);
    final startedAt = DateTime.utc(2026, 1, 2, 12);
    var now = startedAt;
    final controller = PracticeSessionController(
      exercises: [exercise],
      learningEngine: LearningEngine(database: database),
      now: () => now,
    );
    addTearDown(controller.dispose);

    controller.updateFreeResponse(
      'A reusable deployment pipeline hides repeated release steps.',
    );
    controller.setConfidence(0.75);
    expect(controller.state.canSubmit, isTrue);
    now = startedAt.add(const Duration(seconds: 10));
    await controller.submit();

    expect(controller.state.answerRevealed, isTrue);
    expect(controller.state.wasCorrect, isNull);
    expect(controller.state.canSelfAssess, isTrue);
    expect(await database.getReviewHistory('abstraction'), isEmpty);

    now = startedAt.add(const Duration(minutes: 1));
    await controller.selfAssess(correct: true);

    final review = (await database.getReviewHistory('abstraction')).single;
    expect(review.correct, isTrue);
    expect(review.exerciseType, ExerciseType.generation);
    expect(review.responseLatency, const Duration(seconds: 10));
    expect(review.reviewedAt, startedAt.add(const Duration(seconds: 10)));
    expect(controller.state.wasCorrect, isTrue);
    expect(controller.state.correctCount, 1);
  });

  test('multi-concept grading requires the exact set and updates each concept',
      () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    for (final concept in const [
      Concept(
        id: 'regression_to_mean',
        name: 'Regression to the Mean',
        domains: ['statistics'],
        difficulty: 2,
        summary: 'Extremes followed by less extreme observations.',
      ),
      Concept(
        id: 'selection_bias',
        name: 'Selection Bias',
        domains: ['statistics'],
        difficulty: 2,
        summary: 'Selection distorts what is observed.',
      ),
    ]) {
      await database.upsertConcept(concept);
    }
    final exercise = Exercise(
      id: 'synthesis_business_001',
      type: ExerciseType.multiConcept,
      primaryConceptIds: const ['regression_to_mean', 'selection_bias'],
      difficulty: 4,
      domains: const ['business'],
      prompt: 'Choose every abstraction needed.',
      choices: const [
        'regression_to_mean',
        'selection_bias',
        'opportunity_cost',
      ],
      answers: const ['regression_to_mean', 'selection_bias'],
      explanation: 'The branches were selected for extreme noisy results.',
      payload: const {'max_selections': 3},
    );
    await database.upsertExercise(exercise);
    final controller = PracticeSessionController(
      exercises: [exercise],
      learningEngine: LearningEngine(database: database),
    );
    addTearDown(controller.dispose);

    controller.toggleChoice('regression_to_mean');
    controller.toggleChoice('selection_bias');
    expect(
      controller.state.selectedChoices,
      ['regression_to_mean', 'selection_bias'],
    );
    controller.toggleChoice('opportunity_cost');
    controller.setConfidence(0.5);
    await controller.submit();

    expect(controller.state.wasCorrect, isFalse);
    expect(
      (await database.getReviewHistory('regression_to_mean')).single.correct,
      isFalse,
    );
    expect(
      (await database.getReviewHistory('selection_bias')).single.correct,
      isFalse,
    );
    expect(
      (await database.getConceptMastery('regression_to_mean'))?.exposureCount,
      1,
    );
    expect(
      (await database.getConceptMastery('selection_bias'))?.exposureCount,
      1,
    );
  });

  test('ordering grades the learner-controlled sequence exactly', () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    const concept = Concept(
      id: 'abstraction',
      name: 'Abstraction',
      domains: ['reasoning'],
      difficulty: 1,
      summary: 'Preserve structure while hiding detail.',
    );
    final exercise = Exercise(
      id: 'abstraction_ordering_001',
      type: ExerciseType.ordering,
      primaryConceptIds: const ['abstraction'],
      difficulty: 2,
      domains: const ['design'],
      prompt: 'Arrange the modeling process.',
      choices: const [
        'Observe repeated details',
        'Use the compact model',
        'Identify shared structure',
      ],
      answers: const [
        'Observe repeated details',
        'Identify shared structure',
        'Use the compact model',
      ],
      explanation: 'Structure is identified before the model is used.',
    );
    await database.upsertConcept(concept);
    await database.upsertExercise(exercise);
    final controller = PracticeSessionController(
      exercises: [exercise],
      learningEngine: LearningEngine(database: database),
    );
    addTearDown(controller.dispose);

    expect(controller.state.orderedChoices, exercise.choices);
    controller.moveOrderedChoice('Identify shared structure', -1);
    expect(controller.state.orderedChoices, exercise.answers);
    controller.setConfidence(0.75);
    await controller.submit();

    expect(controller.state.wasCorrect, isTrue);
    expect(
      (await database.getReviewHistory('abstraction')).single.exerciseType,
      ExerciseType.ordering,
    );
  });
}
