import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/repositories/learning_providers.dart';
import 'learning_analytics.dart';

final learningAnalyticsClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

final learningAnalyticsProvider =
    FutureProvider<LearningAnalyticsSnapshot>((ref) async {
  final conceptsFuture = ref.watch(conceptsProvider.future);
  final masteriesFuture = ref.watch(conceptMasteriesProvider.future);
  final reviewsFuture = ref.watch(reviewHistoryProvider.future);
  final concepts = await conceptsFuture;
  final masteries = await masteriesFuture;
  final reviews = await reviewsFuture;
  return LearningAnalyticsSnapshot.build(
    concepts: concepts,
    masteries: masteries,
    reviews: reviews,
    now: ref.watch(learningAnalyticsClockProvider)(),
  );
});
