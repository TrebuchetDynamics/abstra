import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_service.dart';
import '../../core/learning/learning_engine.dart';
import '../../core/repositories/learning_providers.dart';
import 'practice_session_controller.dart';

final practiceSessionControllerProvider = StateNotifierProvider.autoDispose
    .family<PracticeSessionController, PracticeSessionState, String>(
        (ref, conceptId) {
  final exercises = ref
      .watch(exercisesForConceptProvider(conceptId))
      .requireValue
      .where((exercise) => exercise.isSupportedInPractice)
      .toList(growable: false);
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
