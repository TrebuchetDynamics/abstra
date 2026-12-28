import '../../core/models/concept.dart';
import '../../core/models/concept_mastery.dart';
import '../../core/models/exercise.dart';

enum DailyActivityKind { newConcept, review, transfer, contrast, synthesis }

class DailySessionConfig {
  final int newConcepts;
  final int reviews;
  final int transfer;
  final int contrast;
  final int synthesis;

  const DailySessionConfig({
    this.newConcepts = 3,
    this.reviews = 8,
    this.transfer = 4,
    this.contrast = 2,
    this.synthesis = 1,
  })  : assert(newConcepts >= 0),
        assert(reviews >= 0),
        assert(transfer >= 0),
        assert(contrast >= 0),
        assert(synthesis >= 0);

  int get activityCount =>
      newConcepts + reviews + transfer + contrast + synthesis;

  int get estimatedMinutes =>
      (newConcepts * 1.5 + reviews * 0.75 + transfer + contrast + synthesis * 2)
          .ceil();

  DailySessionConfig copyWith({
    int? newConcepts,
    int? reviews,
    int? transfer,
    int? contrast,
    int? synthesis,
  }) {
    return DailySessionConfig(
      newConcepts: newConcepts ?? this.newConcepts,
      reviews: reviews ?? this.reviews,
      transfer: transfer ?? this.transfer,
      contrast: contrast ?? this.contrast,
      synthesis: synthesis ?? this.synthesis,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DailySessionConfig &&
      newConcepts == other.newConcepts &&
      reviews == other.reviews &&
      transfer == other.transfer &&
      contrast == other.contrast &&
      synthesis == other.synthesis;

  @override
  int get hashCode => Object.hash(
        newConcepts,
        reviews,
        transfer,
        contrast,
        synthesis,
      );
}

class DailySessionItem {
  final DailyActivityKind kind;
  final Concept concept;
  final Exercise exercise;

  const DailySessionItem({
    required this.kind,
    required this.concept,
    required this.exercise,
  });
}

class DailySessionPlan {
  final List<DailySessionItem> items;

  DailySessionPlan(List<DailySessionItem> items)
      : items = List.unmodifiable(items);

  int count(DailyActivityKind kind) =>
      items.where((item) => item.kind == kind).length;

  int get estimatedMinutes {
    final minutes = items.fold<double>(0, (total, item) {
      return total +
          switch (item.kind) {
            DailyActivityKind.newConcept => 1.5,
            DailyActivityKind.review => 0.75,
            DailyActivityKind.transfer => 1,
            DailyActivityKind.contrast => 1,
            DailyActivityKind.synthesis => 2,
          };
    });
    return minutes.ceil();
  }
}

class DailySessionPlanner {
  const DailySessionPlanner();

  DailySessionPlan createPlan({
    required DateTime now,
    required List<Concept> concepts,
    required List<ConceptMastery> masteries,
    required List<Exercise> exercises,
    DailySessionConfig config = const DailySessionConfig(),
  }) {
    final conceptById = {for (final concept in concepts) concept.id: concept};
    final masteryById = {
      for (final mastery in masteries) mastery.conceptId: mastery,
    };
    final selectedIds = <String>{};
    final usedDomains = <String>{};
    final items = <DailySessionItem>[];
    final supported = exercises
        .where((exercise) =>
            exercise.isSupportedInPractice &&
            conceptById.containsKey(exercise.primaryConceptIds.first))
        .toList(growable: false);

    Exercise? choose(List<Exercise> candidates) {
      final available = candidates
          .where((exercise) => !selectedIds.contains(exercise.id))
          .toList(growable: false)
        ..sort((left, right) {
          final leftDomain =
              left.domains.isEmpty ? 'general' : left.domains.first;
          final rightDomain =
              right.domains.isEmpty ? 'general' : right.domains.first;
          final domainComparison = (usedDomains.contains(leftDomain) ? 1 : 0)
              .compareTo(usedDomains.contains(rightDomain) ? 1 : 0);
          if (domainComparison != 0) return domainComparison;
          final difficultyComparison =
              left.difficulty.compareTo(right.difficulty);
          if (difficultyComparison != 0) return difficultyComparison;
          return left.id.compareTo(right.id);
        });
      return available.isEmpty ? null : available.first;
    }

    void add(DailyActivityKind kind, Exercise exercise) {
      final concept = conceptById[exercise.primaryConceptIds.first];
      if (concept == null || !selectedIds.add(exercise.id)) return;
      if (exercise.domains.isNotEmpty) usedDomains.add(exercise.domains.first);
      items.add(
        DailySessionItem(kind: kind, concept: concept, exercise: exercise),
      );
    }

    final unseen = concepts
        .where((concept) => (masteryById[concept.id]?.exposureCount ?? 0) == 0)
        .toList(growable: false)
      ..sort((left, right) {
        final difficulty = left.difficulty.compareTo(right.difficulty);
        return difficulty != 0
            ? difficulty
            : left.source.name.compareTo(right.source.name);
      });
    var newConceptsAdded = 0;
    for (final concept in unseen) {
      if (newConceptsAdded >= config.newConcepts) break;
      final candidates = supported
          .where((exercise) =>
              exercise.primaryConceptIds.contains(concept.id) &&
              exercise.type != ExerciseType.transfer &&
              exercise.type != ExerciseType.contrast &&
              exercise.type != ExerciseType.multiConcept)
          .toList(growable: false);
      final exercise = choose(candidates);
      if (exercise != null) {
        add(DailyActivityKind.newConcept, exercise);
        newConceptsAdded += 1;
      }
    }

    final due = masteries
        .where((mastery) =>
            mastery.exposureCount > 0 &&
            mastery.nextReviewAt != null &&
            !mastery.nextReviewAt!.isAfter(now))
        .toList(growable: false)
      ..sort(
          (left, right) => left.nextReviewAt!.compareTo(right.nextReviewAt!));
    var reviewsAdded = 0;
    for (final mastery in due) {
      if (reviewsAdded >= config.reviews) break;
      final candidates = supported
          .where((exercise) =>
              exercise.primaryConceptIds.contains(mastery.conceptId) &&
              exercise.type != ExerciseType.transfer &&
              exercise.type != ExerciseType.contrast &&
              exercise.type != ExerciseType.multiConcept)
          .toList(growable: false);
      final exercise = choose(candidates);
      if (exercise != null) {
        add(DailyActivityKind.review, exercise);
        reviewsAdded += 1;
      }
    }

    void addSpecial(
      DailyActivityKind kind,
      ExerciseType type,
      int limit,
    ) {
      for (var index = 0; index < limit; index++) {
        final exercise = choose(
          supported.where((exercise) => exercise.type == type).toList(),
        );
        if (exercise == null) break;
        add(kind, exercise);
      }
    }

    addSpecial(
        DailyActivityKind.transfer, ExerciseType.transfer, config.transfer);
    addSpecial(
        DailyActivityKind.contrast, ExerciseType.contrast, config.contrast);
    addSpecial(
      DailyActivityKind.synthesis,
      ExerciseType.multiConcept,
      config.synthesis,
    );

    return DailySessionPlan(items);
  }
}
