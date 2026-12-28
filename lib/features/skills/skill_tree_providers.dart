import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/repositories/learning_providers.dart';
import 'skill_tree_model.dart';

final skillTreeClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

final skillTreeProvider = FutureProvider<SkillTreeData>((ref) async {
  final conceptsFuture = ref.watch(conceptsProvider.future);
  final relationshipsFuture = ref.watch(conceptRelationshipsProvider.future);
  final masteriesFuture = ref.watch(conceptMasteriesProvider.future);
  return SkillTreeData.build(
    concepts: await conceptsFuture,
    relationships: await relationshipsFuture,
    masteries: await masteriesFuture,
    now: ref.watch(skillTreeClockProvider)(),
  );
});
