import '../../core/models/concept.dart';
import '../../core/models/concept_mastery.dart';
import '../../core/models/exercise.dart';
import '../../core/models/review_response.dart';

class DomainPerformance {
  final String domain;
  final int attempts;
  final int correct;

  const DomainPerformance({
    required this.domain,
    required this.attempts,
    required this.correct,
  });

  double get accuracy => attempts == 0 ? 0 : correct / attempts;
}

class ConfidenceBucket {
  final double statedConfidence;
  final int attempts;
  final int correct;

  const ConfidenceBucket({
    required this.statedConfidence,
    required this.attempts,
    required this.correct,
  });

  double get actualAccuracy => attempts == 0 ? 0 : correct / attempts;
}

class LearningAnalyticsSnapshot {
  final int totalConcepts;
  final int conceptsEncountered;
  final int conceptsMastered;
  final int reviewsDue;
  final int totalReviews;
  final int recentConceptsReviewed;
  final double accuracy;
  final double retentionScore;
  final double calibrationError;
  final double transferAccuracy;
  final double discriminationAccuracy;
  final double sameDomainAccuracy;
  final double transferGap;
  final double averageRecognition;
  final double averageDiscrimination;
  final double averageApplication;
  final double averageTransfer;
  final List<DomainPerformance> domainPerformance;
  final List<ConfidenceBucket> confidenceBuckets;

  const LearningAnalyticsSnapshot({
    required this.totalConcepts,
    required this.conceptsEncountered,
    required this.conceptsMastered,
    required this.reviewsDue,
    required this.totalReviews,
    required this.recentConceptsReviewed,
    required this.accuracy,
    required this.retentionScore,
    required this.calibrationError,
    required this.transferAccuracy,
    required this.discriminationAccuracy,
    required this.sameDomainAccuracy,
    required this.transferGap,
    required this.averageRecognition,
    required this.averageDiscrimination,
    required this.averageApplication,
    required this.averageTransfer,
    required this.domainPerformance,
    required this.confidenceBuckets,
  });

  bool get hasLearningData => conceptsEncountered > 0 || totalReviews > 0;

  factory LearningAnalyticsSnapshot.build({
    required List<Concept> concepts,
    required List<ConceptMastery> masteries,
    required List<ReviewResponse> reviews,
    required DateTime now,
  }) {
    final encountered = masteries
        .where((mastery) => mastery.exposureCount > 0)
        .toList(growable: false);
    final correct = reviews.where((review) => review.correct).length;
    final transferReviews = reviews
        .where((review) => review.exerciseType == ExerciseType.transfer)
        .toList(growable: false);
    final sameDomainReviews = reviews
        .where((review) => review.exerciseType != ExerciseType.transfer)
        .toList(growable: false);
    final contrastReviews = reviews
        .where((review) => review.exerciseType == ExerciseType.contrast)
        .toList(growable: false);
    final confidenceReviews = reviews
        .where((review) => review.confidence != null)
        .toList(growable: false);

    final domainGroups = <String, List<ReviewResponse>>{};
    for (final review in reviews) {
      final domain =
          review.domain.trim().isEmpty ? 'unspecified' : review.domain;
      domainGroups.putIfAbsent(domain, () => []).add(review);
    }
    final domainPerformance = domainGroups.entries
        .map(
          (entry) => DomainPerformance(
            domain: entry.key,
            attempts: entry.value.length,
            correct: entry.value.where((review) => review.correct).length,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) {
        final byAccuracy = b.accuracy.compareTo(a.accuracy);
        if (byAccuracy != 0) return byAccuracy;
        final byAttempts = b.attempts.compareTo(a.attempts);
        return byAttempts != 0 ? byAttempts : a.domain.compareTo(b.domain);
      });

    final confidenceGroups = <double, List<ReviewResponse>>{};
    for (final review in confidenceReviews) {
      confidenceGroups.putIfAbsent(review.confidence!, () => []).add(review);
    }
    final confidenceBuckets = confidenceGroups.entries
        .map(
          (entry) => ConfidenceBucket(
            statedConfidence: entry.key,
            attempts: entry.value.length,
            correct: entry.value.where((review) => review.correct).length,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) => b.statedConfidence.compareTo(a.statedConfidence));

    final recentCutoff = now.subtract(const Duration(days: 30));
    final recentConceptIds = reviews
        .where((review) => !review.reviewedAt.isBefore(recentCutoff))
        .map((review) => review.conceptId)
        .toSet();
    final sameDomainAccuracy = _accuracy(sameDomainReviews);
    final transferAccuracy = _accuracy(transferReviews);

    return LearningAnalyticsSnapshot(
      totalConcepts: concepts.length,
      conceptsEncountered: encountered.length,
      conceptsMastered:
          encountered.where((mastery) => mastery.overallScore >= 0.8).length,
      reviewsDue: encountered
          .where((mastery) =>
              mastery.nextReviewAt != null &&
              !mastery.nextReviewAt!.isAfter(now))
          .length,
      totalReviews: reviews.length,
      recentConceptsReviewed: recentConceptIds.length,
      accuracy: reviews.isEmpty ? 0 : correct / reviews.length,
      retentionScore: _average(
        encountered.map((mastery) => mastery.retrievalStrength),
      ),
      calibrationError: _average(
        confidenceReviews.map(
          (review) => (review.confidence! - (review.correct ? 1 : 0)).abs(),
        ),
      ),
      transferAccuracy: transferAccuracy,
      discriminationAccuracy: _accuracy(contrastReviews),
      sameDomainAccuracy: sameDomainAccuracy,
      transferGap: sameDomainAccuracy - transferAccuracy,
      averageRecognition:
          _average(encountered.map((mastery) => mastery.recognitionScore)),
      averageDiscrimination:
          _average(encountered.map((mastery) => mastery.discriminationScore)),
      averageApplication:
          _average(encountered.map((mastery) => mastery.applicationScore)),
      averageTransfer:
          _average(encountered.map((mastery) => mastery.transferScore)),
      domainPerformance: List.unmodifiable(domainPerformance),
      confidenceBuckets: List.unmodifiable(confidenceBuckets),
    );
  }
}

double _accuracy(List<ReviewResponse> reviews) {
  if (reviews.isEmpty) return 0;
  return reviews.where((review) => review.correct).length / reviews.length;
}

double _average(Iterable<double> values) {
  var count = 0;
  var total = 0.0;
  for (final value in values) {
    count += 1;
    total += value;
  }
  return count == 0 ? 0 : total / count;
}
