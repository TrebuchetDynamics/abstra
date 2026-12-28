import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_service.dart';
import '../../core/learning/learning_engine.dart';
import '../../core/models/exercise.dart';
import '../../core/repositories/learning_providers.dart';
import 'practice_session_controller.dart';

// Read once per visit. Repository refreshes must not shuffle active questions.
final activeConceptExercisesProvider = FutureProvider.autoDispose
    .family<List<Exercise>, String>((ref, conceptId) async {
  final items = await ref.read(exercisesForConceptProvider(conceptId).future);
  return List.unmodifiable(items.where((item) => item.isSupportedInPractice));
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
