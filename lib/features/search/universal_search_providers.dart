import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/repositories/learning_providers.dart';
import '../../l10n/l10n.dart';
import 'universal_search_engine.dart';

typedef SearchRequest = ({String query, AppLocalizations labels});

final universalSearchProvider = FutureProvider.autoDispose
    .family<List<UniversalSearchResult>, SearchRequest>((ref, request) async {
  final normalizedQuery = request.query.trim();
  if (normalizedQuery.isEmpty) return const [];

  final concepts = await ref.watch(conceptsProvider.future);
  final relationships = await ref.watch(conceptRelationshipsProvider.future);
  final exercises = await ref.watch(exercisesProvider.future);
  return const UniversalSearchEngine().search(
    query: normalizedQuery,
    concepts: concepts,
    relationships: relationships,
    exercises: exercises,
    termLabel: request.labels.term,
    exerciseLabel: request.labels.exerciseLabel,
  );
});
