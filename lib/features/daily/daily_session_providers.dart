import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/database_service.dart';
import '../../core/learning/learning_engine.dart';
import '../../core/repositories/learning_providers.dart';
import '../practice/practice_session_controller.dart';
import 'daily_session_planner.dart';
import 'daily_session_preferences.dart';

final dailySessionClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

final dailySharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

final dailySessionPreferencesProvider =
    FutureProvider<DailySessionPreferences>((ref) async {
  return DailySessionPreferences(
    await ref.watch(dailySharedPreferencesProvider.future),
  );
});

final dailySessionConfigProvider =
    FutureProvider<DailySessionConfig>((ref) async {
  final preferences = await ref.watch(dailySessionPreferencesProvider.future);
  return preferences.load();
});

final dailySessionPlanProvider = FutureProvider<DailySessionPlan>((ref) async {
  final conceptsFuture = ref.watch(conceptsProvider.future);
  final masteriesFuture = ref.watch(conceptMasteriesProvider.future);
  final exercisesFuture = ref.watch(exercisesProvider.future);
  final configFuture = ref.watch(dailySessionConfigProvider.future);
  final concepts = await conceptsFuture;
  final masteries = await masteriesFuture;
  final exercises = await exercisesFuture;
  final config = await configFuture;
  return const DailySessionPlanner().createPlan(
    now: ref.watch(dailySessionClockProvider)(),
    concepts: concepts,
    masteries: masteries,
    exercises: exercises.map((e) => e.source).toList(growable: false),
    config: config,
  );
});

// The preview follows mastery. Once practice starts, keep the same plan until
// the practice route closes, even if saving a review empties the preview.
final activeDailyPlanProvider = FutureProvider.autoDispose<DailySessionPlan>(
  (ref) => ref.read(dailySessionPlanProvider.future),
);

final dailyPracticeSessionControllerProvider = StateNotifierProvider
    .autoDispose<PracticeSessionController, PracticeSessionState>((ref) {
  final plan = ref.watch(activeDailyPlanProvider).requireValue;
  if (plan.items.isEmpty) {
    throw StateError('The daily session has no activities');
  }
  return PracticeSessionController(
    exercises: plan.items.map((item) => item.exercise).toList(growable: false),
    learningEngine: LearningEngine(
      database: ref.watch(databaseServiceProvider),
    ),
    onReviewSaved: (conceptId) {
      ref.invalidate(conceptMasteryProvider(conceptId));
      ref.invalidate(conceptMasteriesProvider);
      ref.invalidate(reviewHistoryProvider);
    },
  );
});
