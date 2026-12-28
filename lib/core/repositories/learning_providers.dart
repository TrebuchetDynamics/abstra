import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/language.dart';
import '../database/database_service.dart';
import '../models/concept.dart';
import '../models/concept_relationship.dart';
import '../models/concept_mastery.dart';
import '../models/exercise.dart';
import '../models/review_response.dart';
import 'concept_repository.dart';
import 'exercise_repository.dart';
import 'mastery_repository.dart';
import 'review_repository.dart';

final conceptRepositoryProvider = Provider<ConceptRepository>((ref) {
  return ConceptRepository(ref.watch(databaseServiceProvider),
      locale: ref.watch(activeLocaleProvider).languageCode);
});

final exerciseRepositoryProvider = Provider<ExerciseRepository>((ref) {
  return ExerciseRepository(ref.watch(databaseServiceProvider),
      locale: ref.watch(activeLocaleProvider).languageCode);
});

final masteryRepositoryProvider = Provider<MasteryRepository>((ref) {
  return MasteryRepository(ref.watch(databaseServiceProvider));
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(databaseServiceProvider));
});

final reviewHistoryProvider = FutureProvider<List<ReviewResponse>>((ref) {
  return ref.watch(reviewRepositoryProvider).getActive();
});

final conceptMasteryProvider =
    FutureProvider.family<ConceptMastery?, String>((ref, conceptId) {
  return ref.watch(masteryRepositoryProvider).getByConceptId(conceptId);
});

final conceptMasteriesProvider = FutureProvider<List<ConceptMastery>>((ref) {
  return ref.watch(masteryRepositoryProvider).getAll();
});

final exercisesProvider = FutureProvider<List<Exercise>>((ref) {
  return ref.watch(exerciseRepositoryProvider).getAll();
});

final conceptsProvider = FutureProvider<List<Concept>>((ref) {
  return ref.watch(conceptRepositoryProvider).getAll();
});

final conceptRelationshipsProvider =
    FutureProvider<List<ConceptRelationship>>((ref) {
  return ref.watch(conceptRepositoryProvider).getRelationships();
});

final conceptProvider = FutureProvider.family<Concept?, String>((ref, id) {
  return ref.watch(conceptRepositoryProvider).getById(id);
});

class ConnectedConcept {
  final String originConceptId;
  final Concept concept;
  final ConceptRelationship relationship;

  const ConnectedConcept({
    required this.originConceptId,
    required this.concept,
    required this.relationship,
  });

  bool get isOutgoing => relationship.sourceConceptId == originConceptId;
}

final connectedConceptsProvider =
    FutureProvider.family<List<ConnectedConcept>, String>(
        (ref, conceptId) async {
  final repository = ref.watch(conceptRepositoryProvider);
  final results = await Future.wait([
    repository.getRelationshipsFor(conceptId),
    repository.getAll(),
  ]);
  final relationships = results[0] as List<ConceptRelationship>;
  final concepts = results[1] as List<Concept>;
  final conceptsById = {for (final concept in concepts) concept.id: concept};

  return relationships
      .map((relationship) {
        final connectedId = relationship.sourceConceptId == conceptId
            ? relationship.targetConceptId
            : relationship.sourceConceptId;
        final concept = conceptsById[connectedId];
        return concept == null
            ? null
            : ConnectedConcept(
                originConceptId: conceptId,
                concept: concept,
                relationship: relationship,
              );
      })
      .whereType<ConnectedConcept>()
      .toList(growable: false);
});

final exercisesForConceptProvider =
    FutureProvider.family<List<Exercise>, String>((ref, conceptId) {
  return ref.watch(exerciseRepositoryProvider).getForConcept(conceptId);
});
