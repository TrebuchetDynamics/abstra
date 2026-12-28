import 'round.dart';
import 'station.dart';

class GymOverview {
  const GymOverview(
      {required this.levels,
      required this.streak,
      required this.hasWorkout,
      required this.finishedToday,
      required this.practicing});
  final Map<Station, int> levels;
  final int streak;
  final bool hasWorkout;
  final bool finishedToday;
  final Set<Station> practicing;
}

class RoundResult {
  const RoundResult(
      this.station, this.passed, this.before, this.after, this.errorPercent,
      {required this.playedLevel});
  final Station station;
  final bool passed;
  // A solo session can change the station level after this puzzle was made.
  final int playedLevel;
  final int before;
  final int after;
  final double? errorPercent;
}

class Workout {
  const Workout({
    required this.id,
    required this.solo,
    required this.startDay,
    required this.initialLevels,
    required this.finalLevels,
    required this.results,
    required this.attemptId,
    required this.position,
    required this.level,
    required this.seed,
    required this.puzzle,
    required this.draft,
  });

  final int id;
  final Station? solo;
  final String startDay;
  final Map<Station, int> initialLevels;

  /// Populated at grading of the last round, including any solo practice.
  final Map<Station, int> finalLevels;
  final List<RoundResult> results;
  final int attemptId;
  final int position;
  final int level;
  final int seed;
  final Puzzle puzzle;
  final DrillDraft draft;

  int get count => solo == null ? workoutOrder.length : 1;
  int get passes => results.where((r) => r.passed).length;
  RoundResult? get result => results.length > position ? results.last : null;
  bool get finished => results.length == count;

  Workout edit(DrillDraft next) => Workout(
      id: id,
      solo: solo,
      startDay: startDay,
      initialLevels: initialLevels,
      finalLevels: finalLevels,
      results: results,
      attemptId: attemptId,
      position: position,
      level: level,
      seed: seed,
      puzzle: puzzle,
      draft: next);
}
