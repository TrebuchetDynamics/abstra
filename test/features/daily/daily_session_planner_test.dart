import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/daily/daily_session_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adapts the daily mix to due, unseen, and varied-domain content', () {
    final now = DateTime.utc(2026, 1, 10, 12);
    const concepts = [
      Concept(
          id: 'a', name: 'A', domains: ['logic'], difficulty: 1, summary: 'A'),
      Concept(
          id: 'b', name: 'B', domains: ['logic'], difficulty: 2, summary: 'B'),
      Concept(
          id: 'c',
          name: 'C',
          domains: ['systems'],
          difficulty: 1,
          summary: 'C'),
      Concept(
          id: 'd',
          name: 'D',
          domains: ['strategy'],
          difficulty: 1,
          summary: 'D'),
    ];
    final masteries = [
      ConceptMastery(
        conceptId: 'a',
        exposureCount: 3,
        nextReviewAt: now.subtract(const Duration(hours: 1)),
      ),
      ConceptMastery(
        conceptId: 'b',
        exposureCount: 2,
        nextReviewAt: now.add(const Duration(days: 2)),
      ),
    ];
    final exercises = [
      _exercise('a_review', 'a', ExerciseType.recognition, 'medicine'),
      _exercise('b_review', 'b', ExerciseType.recognition, 'business'),
      _exercise('c_new', 'c', ExerciseType.recognition, 'sports'),
      _exercise('d_new', 'd', ExerciseType.application, 'engineering'),
      _exercise('a_transfer', 'a', ExerciseType.transfer, 'investing'),
      _exercise('c_contrast', 'c', ExerciseType.contrast, 'policy'),
      _exercise('synthesis', 'a', ExerciseType.multiConcept, 'science'),
    ];

    final plan = const DailySessionPlanner().createPlan(
      now: now,
      concepts: concepts,
      masteries: masteries,
      exercises: exercises,
      config: const DailySessionConfig(
        newConcepts: 2,
        reviews: 1,
        transfer: 1,
        contrast: 1,
        synthesis: 1,
      ),
    );

    expect(plan.items.where((item) => item.kind == DailyActivityKind.review),
        hasLength(1));
    expect(
      plan.items
          .singleWhere((item) => item.kind == DailyActivityKind.review)
          .concept
          .id,
      'a',
    );
    expect(plan.count(DailyActivityKind.newConcept), 2);
    expect(plan.count(DailyActivityKind.transfer), 1);
    expect(plan.count(DailyActivityKind.contrast), 1);
    expect(plan.count(DailyActivityKind.synthesis), 1);
    expect(plan.items.map((item) => item.exercise.id).toSet(),
        hasLength(plan.items.length));
    expect(plan.estimatedMinutes, 8);
  });

  test('backfills new and due slots when early concepts lack exercises', () {
    final now = DateTime.utc(2026, 1, 10, 12);
    const concepts = [
      Concept(
          id: 'a', name: 'A', domains: ['logic'], difficulty: 1, summary: 'A'),
      Concept(
          id: 'b', name: 'B', domains: ['logic'], difficulty: 1, summary: 'B'),
      Concept(
          id: 'c', name: 'C', domains: ['logic'], difficulty: 1, summary: 'C'),
      Concept(
          id: 'd', name: 'D', domains: ['logic'], difficulty: 1, summary: 'D'),
      Concept(
          id: 'e', name: 'E', domains: ['logic'], difficulty: 1, summary: 'E'),
      Concept(
          id: 'f', name: 'F', domains: ['logic'], difficulty: 1, summary: 'F'),
    ];
    final masteries = [
      ConceptMastery(
        conceptId: 'a',
        exposureCount: 2,
        nextReviewAt: now.subtract(const Duration(days: 3)),
      ),
      ConceptMastery(
        conceptId: 'c',
        exposureCount: 2,
        nextReviewAt: now.subtract(const Duration(days: 2)),
      ),
      ConceptMastery(
        conceptId: 'f',
        exposureCount: 2,
        nextReviewAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    final plan = const DailySessionPlanner().createPlan(
      now: now,
      concepts: concepts,
      masteries: masteries,
      exercises: [
        _exercise('c_review', 'c', ExerciseType.recognition, 'business'),
        _exercise('f_review', 'f', ExerciseType.application, 'medicine'),
        _exercise('d_new', 'd', ExerciseType.recognition, 'sports'),
        _exercise('e_new', 'e', ExerciseType.application, 'engineering'),
      ],
      config: const DailySessionConfig(
        newConcepts: 2,
        reviews: 2,
        transfer: 0,
        contrast: 0,
        synthesis: 0,
      ),
    );

    expect(plan.count(DailyActivityKind.newConcept), 2);
    expect(plan.count(DailyActivityKind.review), 2);
    expect(
      plan.items.map((item) => item.exercise.id),
      containsAll(['d_new', 'e_new', 'c_review', 'f_review']),
    );
  });
}

Exercise _exercise(
  String id,
  String conceptId,
  ExerciseType type,
  String domain,
) {
  return Exercise(
    id: id,
    type: type,
    primaryConceptIds: [conceptId],
    difficulty: 1,
    domains: [domain],
    prompt: id,
    choices: const ['yes', 'no'],
    answers: const ['yes'],
  );
}
