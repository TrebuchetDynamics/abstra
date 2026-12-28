import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database_service.dart';
import '../../core/drills/round.dart';
import '../../core/drills/station.dart';
import '../../core/drills/workout.dart';
import '../../core/repositories/workout_repository.dart';
import 'feedback.dart';

final workoutClockProvider = Provider<DateTime Function()>((_) => DateTime.now);
final workoutSeedProvider = Provider<int Function()>((_) {
  final random = Random();
  return () => random.nextInt(1 << 30);
});
final workoutRepositoryProvider = Provider((ref) => WorkoutRepository(
      ref.watch(databaseServiceProvider),
      now: ref.watch(workoutClockProvider),
      nextSeed: ref.watch(workoutSeedProvider),
    ));

final gymOverviewProvider = FutureProvider.autoDispose<GymOverview>(
    (ref) => ref.watch(workoutRepositoryProvider).overview());

final workoutProvider = StateNotifierProvider.autoDispose
    .family<WorkoutController, AsyncValue<Workout>, Station?>((ref, solo) {
  return WorkoutController(
      ref.watch(workoutRepositoryProvider),
      ref.watch(feedbackProvider.notifier),
      solo,
      () => ref.invalidate(gymOverviewProvider));
});

/// An open round depends only on its saved slot, never on the language,
/// theme, station overview or a refresh of the concept library.
class WorkoutController extends StateNotifier<AsyncValue<Workout>> {
  WorkoutController(this._repo, this._feedback, Station? solo, this._refresh)
      : super(const AsyncLoading()) {
    _pending = _load(solo);
  }
  final WorkoutRepository _repo;
  final FeedbackController _feedback;
  final void Function() _refresh;
  late Future<void> _pending;
  bool _busy = false;
  Future<void> get settled => _pending;

  // Buttons can receive an action before a key press has painted.
  DrillDraft get currentDraft => state.requireValue.draft;

  Future<void> _load(Station? solo) async {
    final loaded = await AsyncValue.guard(() => _repo.start(solo));
    if (mounted) state = loaded;
  }

  void key() => _feedback.key();

  // Show key presses immediately. Preserve write order and wait for the
  // last durable draft before closing, grading or moving to a new puzzle.
  void edit(DrillDraft draft) {
    final run = state.valueOrNull;
    if (_busy || run == null || run.result != null) return;
    final next = run.edit(draft);
    state = AsyncData(next);
    _enqueue(() => _repo.save(next));
  }

  void slip(int index) {
    final run = state.valueOrNull;
    if (_busy ||
        run == null ||
        run.result?.passed != false ||
        run.draft is! HoldDraft) {
      return;
    }
    final draft = run.draft as HoldDraft;
    final slip = draft.slip == index ? null : index;
    state = AsyncData(run.edit(HoldDraft(draft.step, draft.entry, slip)));
    _enqueue(() => _repo.markSlip(run, slip));
  }

  void _enqueue(Future<void> Function() write) {
    _pending = _pending
        .then((_) => write())
        .catchError((Object error, StackTrace stack) {
      if (mounted) state = AsyncError(error, stack);
    });
  }

  void commit(DrillDraft draft) {
    final run = state.valueOrNull;
    if (_busy ||
        run == null ||
        run.result != null ||
        draft.grade(run.puzzle) == null) {
      return;
    }
    _feedback.commit();
    _busy = true;
    _enqueue(() async {
      try {
        final graded = await _repo.commit(run.edit(draft));
        if (!mounted) return;
        state = AsyncData(graded);
        _refresh();
        if (graded.result case final result?) _feedback.result(result);
      } finally {
        _busy = false;
      }
    });
  }

  void next() {
    final run = state.valueOrNull;
    if (_busy || run == null || run.result == null || run.finished) return;
    _busy = true;
    _enqueue(() async {
      try {
        final next = await _repo.advance(run);
        if (mounted) state = AsyncData(next);
      } finally {
        _busy = false;
      }
    });
  }
}
