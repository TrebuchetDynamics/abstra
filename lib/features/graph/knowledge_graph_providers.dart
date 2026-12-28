import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/repositories/learning_providers.dart';
import 'knowledge_graph_model.dart';

final knowledgeGraphClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

final knowledgeGraphProvider = FutureProvider<KnowledgeGraphData>((ref) async {
  final concepts = await ref.watch(conceptsProvider.future);
  final relationships = await ref.watch(conceptRelationshipsProvider.future);
  final masteries = await ref.watch(conceptMasteriesProvider.future);
  return KnowledgeGraphData.build(
    concepts: concepts,
    relationships: relationships,
    masteries: masteries,
    now: ref.watch(knowledgeGraphClockProvider)(),
  );
});
