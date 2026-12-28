import 'dart:math' as math;

import '../models/concept_mastery.dart';
import '../models/exercise.dart';
import '../models/review_response.dart';

class MasteryScheduler {
  const MasteryScheduler();

  ConceptMastery applyReview({
    required ConceptMastery? current,
    required ReviewResponse response,
  }) {
    final previous = current ?? ConceptMastery(conceptId: response.conceptId);
    if (previous.conceptId != response.conceptId) {
      throw ArgumentError('Review response does not match mastery concept');
    }

    final elapsedDays = previous.lastReviewedAt == null
        ? 0.0
        : math.max(
            0.0,
            response.reviewedAt.difference(previous.lastReviewedAt!).inMinutes /
                Duration.minutesPerDay,
          );
    final previousStability =
        previous.stability <= 0 ? 0.8 : previous.stability;
    final retrievability = previous.lastReviewedAt == null
        ? 0.0
        : math.pow(0.9, elapsedDays / previousStability).toDouble();

    final latencySeconds = response.responseLatency.inMilliseconds / 1000;
    final latencyQuality = _clamp(
      1 - math.max(0.0, latencySeconds - 5) / 115 * 0.45,
      0.55,
      1,
    );
    final confidenceQuality =
        response.correct ? 0.75 + 0.25 * (response.confidence ?? 0.6) : 0.0;
    final difficultyWeight = 0.8 + response.exerciseDifficulty * 0.08;
    final quality = response.correct
        ? _clamp(latencyQuality * confidenceQuality * difficultyWeight, 0, 1)
        : 0.0;
    final learningRate =
        _clamp(0.16 + response.exerciseDifficulty * 0.04, 0.2, 0.36);

    final targets = _scoreTargets(response.exerciseType);
    double updateScore(double score, bool targeted) {
      if (!targeted) return score;
      if (response.correct) {
        return _clamp(score + learningRate * (1 - score) * quality, 0, 1);
      }
      return _clamp(score * (1 - learningRate * 1.25), 0, 1);
    }

    final stability = response.correct
        ? math.max(
            1.0,
            previousStability *
                (1 +
                    quality *
                        (0.45 + (1 - retrievability) * 0.65) *
                        (11 - previous.difficulty) /
                        10),
          )
        : math.max(0.5, previousStability * (0.35 + retrievability * 0.15));
    final difficulty = _clamp(
      previous.difficulty +
          (response.correct
              ? -0.2 * quality
              : 0.7 + (response.confidence ?? 0) * 0.3),
      1,
      10,
    );
    final retrievalStrength = response.correct
        ? _clamp(
            previous.retrievalStrength +
                0.35 * (quality - previous.retrievalStrength),
            0,
            1,
          )
        : _clamp(previous.retrievalStrength * 0.35, 0, 1);

    var calibration = previous.confidenceCalibration;
    var confidenceCount = previous.confidenceObservationCount;
    if (response.confidence != null) {
      final outcome = response.correct ? 1.0 : 0.0;
      final error = (response.confidence! - outcome).abs();
      confidenceCount += 1;
      calibration =
          (calibration * previous.confidenceObservationCount + error) /
              confidenceCount;
    }

    final intervalHours = response.correct
        ? math.max(
            24,
            (stability * 24 * (0.8 + retrievalStrength * 0.4)).round(),
          )
        : 12;

    return ConceptMastery(
      conceptId: previous.conceptId,
      exposureCount: previous.exposureCount + 1,
      recognitionScore:
          updateScore(previous.recognitionScore, targets.recognition),
      discriminationScore:
          updateScore(previous.discriminationScore, targets.discrimination),
      applicationScore:
          updateScore(previous.applicationScore, targets.application),
      transferScore: updateScore(previous.transferScore, targets.transfer),
      retrievalStrength: retrievalStrength,
      stability: stability,
      difficulty: difficulty,
      lastReviewedAt: response.reviewedAt,
      nextReviewAt: response.reviewedAt.add(Duration(hours: intervalHours)),
      lapses: previous.lapses + (response.correct ? 0 : 1),
      confidenceCalibration: calibration,
      confidenceObservationCount: confidenceCount,
    );
  }

  _ScoreTargets _scoreTargets(ExerciseType type) {
    return switch (type) {
      ExerciseType.recognition ||
      ExerciseType.counterexample =>
        const _ScoreTargets(recognition: true),
      ExerciseType.contrast ||
      ExerciseType.causalStructure ||
      ExerciseType.graphCompletion =>
        const _ScoreTargets(discrimination: true),
      ExerciseType.application ||
      ExerciseType.generation ||
      ExerciseType.explanation ||
      ExerciseType.ordering =>
        const _ScoreTargets(application: true),
      ExerciseType.transfer => const _ScoreTargets(transfer: true),
      ExerciseType.multiConcept =>
        const _ScoreTargets(application: true, transfer: true),
    };
  }

  double _clamp(double value, double minimum, double maximum) {
    return math.max(minimum, math.min(maximum, value));
  }
}

class _ScoreTargets {
  final bool recognition;
  final bool discrimination;
  final bool application;
  final bool transfer;

  const _ScoreTargets({
    this.recognition = false,
    this.discrimination = false,
    this.application = false,
    this.transfer = false,
  });
}
