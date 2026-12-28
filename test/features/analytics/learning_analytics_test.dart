import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/features/analytics/learning_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calculates mastery, calibration, transfer gap, and domains', () {
    final now = DateTime.utc(2026, 2, 1);
    const concepts = [
      Concept(
          id: 'a',
          name: 'A',
          domains: ['probability'],
          difficulty: 1,
          summary: 'A'),
      Concept(
          id: 'b',
          name: 'B',
          domains: ['systems'],
          difficulty: 1,
          summary: 'B'),
      Concept(
          id: 'c',
          name: 'C',
          domains: ['strategy'],
          difficulty: 1,
          summary: 'C'),
    ];
    final masteries = [
      ConceptMastery(
        conceptId: 'a',
        exposureCount: 10,
        recognitionScore: 0.9,
        discriminationScore: 0.9,
        applicationScore: 0.9,
        transferScore: 0.9,
        retrievalStrength: 0.8,
        nextReviewAt: now.add(const Duration(days: 2)),
      ),
      ConceptMastery(
        conceptId: 'b',
        exposureCount: 4,
        recognitionScore: 0.6,
        discriminationScore: 0.4,
        applicationScore: 0.5,
        transferScore: 0.3,
        retrievalStrength: 0.5,
        nextReviewAt: now.subtract(const Duration(hours: 1)),
      ),
    ];
    ReviewResponse response(
      String id,
      String conceptId,
      ExerciseType type,
      String domain,
      bool correct,
      double confidence,
    ) =>
        ReviewResponse(
          exerciseId: id,
          conceptId: conceptId,
          exerciseType: type,
          domain: domain,
          exerciseDifficulty: 2,
          correct: correct,
          responseLatency: const Duration(seconds: 8),
          confidence: confidence,
          reviewedAt: now.subtract(const Duration(days: 3)),
        );
    final reviews = [
      response('r1', 'a', ExerciseType.recognition, 'probability', true, 0.95),
      response('r2', 'a', ExerciseType.application, 'business', false, 0.75),
      response('r3', 'a', ExerciseType.transfer, 'investing', true, 0.50),
      response('r4', 'b', ExerciseType.contrast, 'systems', false, 0.25),
    ];

    final stats = LearningAnalyticsSnapshot.build(
      concepts: concepts,
      masteries: masteries,
      reviews: reviews,
      now: now,
    );

    expect(stats.totalConcepts, 3);
    expect(stats.conceptsEncountered, 2);
    expect(stats.conceptsMastered, 1);
    expect(stats.reviewsDue, 1);
    expect(stats.totalReviews, 4);
    expect(stats.accuracy, 0.5);
    expect(stats.retentionScore, closeTo(0.65, 0.0001));
    expect(stats.calibrationError, closeTo(0.3875, 0.0001));
    expect(stats.transferAccuracy, 1);
    expect(stats.discriminationAccuracy, 0);
    expect(stats.transferGap, closeTo(-2 / 3, 0.0001));
    expect(stats.recentConceptsReviewed, 2);
    expect(stats.domainPerformance.first.domain, 'investing');
    expect(stats.domainPerformance.first.accuracy, 1);
    expect(stats.confidenceBuckets, hasLength(4));
    expect(stats.averageRecognition, closeTo(0.75, 0.0001));
    expect(stats.averageTransfer, closeTo(0.6, 0.0001));
  });

  test('returns useful zero values before the first review', () {
    final stats = LearningAnalyticsSnapshot.build(
      concepts: const [],
      masteries: const [],
      reviews: const [],
      now: DateTime.utc(2026),
    );

    expect(stats.hasLearningData, isFalse);
    expect(stats.accuracy, 0);
    expect(stats.domainPerformance, isEmpty);
    expect(stats.confidenceBuckets, isEmpty);
  });
}
