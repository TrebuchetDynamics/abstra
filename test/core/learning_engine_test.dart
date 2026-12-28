import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('submitting a review atomically stores history and updated mastery',
      () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    final engine = LearningEngine(database: database);
    final response = ReviewResponse(
      exerciseId: 'rt_mean_business',
      conceptId: 'regression_to_mean',
      exerciseType: ExerciseType.recognition,
      domain: 'business',
      exerciseDifficulty: 3,
      correct: true,
      responseLatency: const Duration(seconds: 4),
      confidence: 0.75,
      reviewedAt: DateTime.utc(2026, 7, 10, 12),
    );

    final updated = await engine.submitReview(response);

    final storedMastery =
        await database.getConceptMastery('regression_to_mean');
    final history = await database.getReviewHistory('regression_to_mean');
    final allHistory = await database.getReviewHistoryAll();
    expect(storedMastery?.exposureCount, 1);
    expect(allHistory.single.exerciseId, response.exerciseId);
    expect(storedMastery?.recognitionScore, updated.recognitionScore);
    expect(history, hasLength(1));
    expect(history.single.exerciseId, response.exerciseId);
    expect(history.single.correct, isTrue);
    expect(history.single.confidence, 0.75);
    expect(history.single.responseLatency, const Duration(seconds: 4));
  });
}
