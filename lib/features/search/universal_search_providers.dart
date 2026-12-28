import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/repositories/learning_providers.dart';
import 'universal_search_engine.dart';

final universalSearchProvider = FutureProvider.autoDispose
    .family<List<UniversalSearchResult>, String>((ref, query) async {
  final normalizedQuery = query.trim();
  if (normalizedQuery.isEmpty) return const [];

  final concepts = await ref.watch(conceptsProvider.future);
  final relationships = await ref.watch(conceptRelationshipsProvider.future);
  final exercises = await ref.watch(exercisesProvider.future);
  return const UniversalSearchEngine().search(
    query: normalizedQuery,
    concepts: concepts,
    relationships: relationships,
    exercises: exercises,
  );
});
