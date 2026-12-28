import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_service.dart';
import '../../core/learning/learning_engine.dart';
import '../../core/models/exercise.dart';
import '../../core/repositories/learning_providers.dart';
import '../../l10n/language.dart';
import 'practice_session_controller.dart';

// Read once per visit. Repository refreshes must not shuffle active questions.
final activeConceptExercisesProvider = FutureProvider.autoDispose
    .family<List<Exercise>, String>((ref, conceptId) async {
  final items = await ref.read(exercisesForConceptProvider(conceptId).future);
  return List.unmodifiable(items
      .where((item) => item.isSupportedInPractice)
      .map((item) => item.source));
});

final practiceSessionControllerProvider = StateNotifierProvider.autoDispose
    .family<PracticeSessionController, PracticeSessionState, String>(
        (ref, conceptId) {
  final exercises =
      ref.watch(activeConceptExercisesProvider(conceptId)).requireValue;
  if (exercises.isEmpty) {
    throw StateError('No supported exercises available for $conceptId');
  }
  return PracticeSessionController(
    exercises: exercises,
    learningEngine: LearningEngine(
      database: ref.watch(databaseServiceProvider),
    ),
    onReviewSaved: (reviewedConceptId) {
      ref.invalidate(conceptMasteryProvider(reviewedConceptId));
      ref.invalidate(conceptMasteriesProvider);
      ref.invalidate(reviewHistoryProvider);
    },
  );
});

// Labels come from the concept repository. Selection, ordering and diagrams
// continue to use the immutable source values in the session controller.
final practiceChoiceNamesProvider = Provider((ref) {
  return ref.watch(conceptsProvider).whenData((concepts) => {
        for (final concept in concepts) concept.id: concept.name,
      });
});

// Prefer a translated concept name over a label repeated in an exercise.
// The pilot can still label a choice whose concept has no translation yet.
final translatedConceptNamesProvider = Provider((ref) {
  final concepts = ref.watch(conceptsProvider).valueOrNull;
  return {
    if (concepts != null)
      for (final concept in concepts)
        if (concept != concept.source) concept.id: concept.name,
  };
});

// This lookup can be refreshed freely. The controller never watches it.
final practiceDisplayProvider =
    FutureProvider.autoDispose.family<Exercise, Exercise>((ref, source) {
  if (ref.watch(activeLocaleProvider).languageCode == 'en') return source;
  return ref.watch(exerciseRepositoryProvider).display(source);
});
