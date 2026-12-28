class ConceptMastery {
  final String conceptId;
  final int exposureCount;
  final double recognitionScore;
  final double discriminationScore;
  final double applicationScore;
  final double transferScore;
  final double retrievalStrength;
  final double stability;
  final double difficulty;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;
  final int lapses;
  final double confidenceCalibration;
  final int confidenceObservationCount;

  const ConceptMastery({
    required this.conceptId,
    this.exposureCount = 0,
    this.recognitionScore = 0,
    this.discriminationScore = 0,
    this.applicationScore = 0,
    this.transferScore = 0,
    this.retrievalStrength = 0,
    this.stability = 0,
    this.difficulty = 5,
    this.lastReviewedAt,
    this.nextReviewAt,
    this.lapses = 0,
    this.confidenceCalibration = 0,
    this.confidenceObservationCount = 0,
  })  : assert(recognitionScore >= 0 && recognitionScore <= 1),
        assert(discriminationScore >= 0 && discriminationScore <= 1),
        assert(applicationScore >= 0 && applicationScore <= 1),
        assert(transferScore >= 0 && transferScore <= 1),
        assert(retrievalStrength >= 0 && retrievalStrength <= 1),
        assert(confidenceCalibration >= 0 && confidenceCalibration <= 1),
        assert(stability >= 0),
        assert(difficulty >= 1 && difficulty <= 10),
        assert(exposureCount >= 0),
        assert(lapses >= 0),
        assert(confidenceObservationCount >= 0);

  double get overallScore =>
      (recognitionScore +
          discriminationScore +
          applicationScore +
          transferScore) /
      4;

  int get overallPercentage => (overallScore * 100).round();

  factory ConceptMastery.fromMap(Map<String, dynamic> map) {
    DateTime? readDate(String key) {
      final milliseconds = map[key] as int?;
      return milliseconds == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
    }

    return ConceptMastery(
      conceptId: map['concept_id'] as String,
      exposureCount: map['exposure_count'] as int,
      recognitionScore: (map['recognition_score'] as num).toDouble(),
      discriminationScore: (map['discrimination_score'] as num).toDouble(),
      applicationScore: (map['application_score'] as num).toDouble(),
      transferScore: (map['transfer_score'] as num).toDouble(),
      retrievalStrength: (map['retrieval_strength'] as num).toDouble(),
      stability: (map['stability'] as num).toDouble(),
      difficulty: (map['difficulty'] as num).toDouble(),
      lastReviewedAt: readDate('last_reviewed_at'),
      nextReviewAt: readDate('next_review_at'),
      lapses: map['lapses'] as int,
      confidenceCalibration: (map['confidence_calibration'] as num).toDouble(),
      confidenceObservationCount:
          map['confidence_observation_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'concept_id': conceptId,
      'exposure_count': exposureCount,
      'recognition_score': recognitionScore,
      'discrimination_score': discriminationScore,
      'application_score': applicationScore,
      'transfer_score': transferScore,
      'retrieval_strength': retrievalStrength,
      'stability': stability,
      'difficulty': difficulty,
      'last_reviewed_at': lastReviewedAt?.millisecondsSinceEpoch,
      'next_review_at': nextReviewAt?.millisecondsSinceEpoch,
      'lapses': lapses,
      'confidence_calibration': confidenceCalibration,
      'confidence_observation_count': confidenceObservationCount,
    };
  }
}
