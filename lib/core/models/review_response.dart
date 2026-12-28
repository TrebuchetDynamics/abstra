import 'exercise.dart';

class ReviewResponse {
  final String exerciseId;
  final String conceptId;

  /// Source name at review time. Older orphan records may lack a name.
  final String? conceptName;
  final ExerciseType exerciseType;
  final String domain;
  final int exerciseDifficulty;
  final bool correct;
  final Duration responseLatency;
  final double? confidence;
  final DateTime reviewedAt;

  ReviewResponse({
    required this.exerciseId,
    required this.conceptId,
    this.conceptName,
    required this.exerciseType,
    required this.domain,
    required this.exerciseDifficulty,
    required this.correct,
    required this.responseLatency,
    this.confidence,
    required this.reviewedAt,
  })  : assert(exerciseDifficulty >= 1 && exerciseDifficulty <= 5),
        assert(!responseLatency.isNegative),
        assert(confidence == null || (confidence >= 0 && confidence <= 1));

  factory ReviewResponse.fromMap(Map<String, dynamic> map) {
    return ReviewResponse(
      exerciseId: map['exercise_id'] as String,
      conceptId: map['concept_id'] as String,
      conceptName: map['concept_name'] as String?,
      exerciseType: ExerciseType.fromStorage(map['exercise_type'] as String),
      domain: map['domain'] as String,
      exerciseDifficulty: map['exercise_difficulty'] as int,
      correct: (map['correct'] as int) == 1,
      responseLatency:
          Duration(milliseconds: map['response_latency_ms'] as int),
      confidence: (map['confidence'] as num?)?.toDouble(),
      reviewedAt: DateTime.fromMillisecondsSinceEpoch(
        map['reviewed_at'] as int,
        isUtc: true,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'exercise_id': exerciseId,
      'concept_id': conceptId,
      if (conceptName != null) 'concept_name': conceptName,
      'exercise_type': exerciseType.storageValue,
      'domain': domain,
      'exercise_difficulty': exerciseDifficulty,
      'correct': correct ? 1 : 0,
      'response_latency_ms': responseLatency.inMilliseconds,
      'confidence': confidence,
      'reviewed_at': reviewedAt.millisecondsSinceEpoch,
    };
  }
}
