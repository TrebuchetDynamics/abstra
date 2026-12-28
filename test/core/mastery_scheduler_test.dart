import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/core/scheduling/mastery_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'a correct recognition review strengthens recognition and schedules review',
      () {
    final reviewedAt = DateTime.utc(2026, 7, 10, 12);
    final response = ReviewResponse(
      exerciseId: 'rt_mean_business',
      conceptId: 'regression_to_mean',
      exerciseType: ExerciseType.recognition,
      domain: 'business',
      exerciseDifficulty: 3,
      correct: true,
      responseLatency: const Duration(seconds: 4),
      confidence: 0.75,
      reviewedAt: reviewedAt,
    );

    final updated = const MasteryScheduler().applyReview(
      current: null,
      response: response,
    );

    expect(updated.exposureCount, 1);
    expect(updated.recognitionScore, greaterThan(0));
    expect(updated.discriminationScore, 0);
    expect(updated.applicationScore, 0);
    expect(updated.transferScore, 0);
    expect(updated.retrievalStrength, greaterThan(0));
    expect(updated.stability, greaterThan(0));
    expect(updated.lastReviewedAt, reviewedAt);
    expect(updated.nextReviewAt!.isAfter(reviewedAt), isTrue);
    expect(updated.lapses, 0);
    expect(updated.confidenceCalibration, closeTo(0.25, 0.0001));
    expect(updated.confidenceObservationCount, 1);
  });

  test('a confident transfer lapse weakens transfer and returns it soon', () {
    final reviewedAt = DateTime.utc(2026, 7, 10, 12);
    final current = ConceptMastery(
      conceptId: 'regression_to_mean',
      exposureCount: 5,
      recognitionScore: 0.8,
      transferScore: 0.8,
      retrievalStrength: 0.7,
      stability: 10,
      difficulty: 4,
      lastReviewedAt: DateTime.utc(2026, 7, 8, 12),
      nextReviewAt: reviewedAt,
      confidenceCalibration: 0.1,
      confidenceObservationCount: 2,
    );
    final response = ReviewResponse(
      exerciseId: 'rt_mean_investing',
      conceptId: 'regression_to_mean',
      exerciseType: ExerciseType.transfer,
      domain: 'investing',
      exerciseDifficulty: 4,
      correct: false,
      responseLatency: const Duration(seconds: 8),
      confidence: 0.95,
      reviewedAt: reviewedAt,
    );

    final updated = const MasteryScheduler().applyReview(
      current: current,
      response: response,
    );

    expect(updated.exposureCount, 6);
    expect(updated.recognitionScore, current.recognitionScore);
    expect(updated.transferScore, lessThan(current.transferScore));
    expect(updated.retrievalStrength, lessThan(current.retrievalStrength));
    expect(updated.stability, lessThan(current.stability));
    expect(updated.difficulty, greaterThan(current.difficulty));
    expect(updated.lapses, 1);
    expect(updated.nextReviewAt, reviewedAt.add(const Duration(hours: 12)));
    expect(updated.confidenceCalibration, closeTo(0.38333, 0.0001));
    expect(updated.confidenceObservationCount, 3);
  });
}
