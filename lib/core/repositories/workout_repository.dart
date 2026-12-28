import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../database/database_service.dart';
import '../drills/claim.dart';
import '../drills/estimate.dart';
import '../drills/round.dart';
import '../drills/rule.dart';
import '../drills/station.dart';
import '../drills/workout.dart';

typedef _Row = Map<String, Object?>;

const _daily = 'workout';
String _day(DateTime local) => local.toIso8601String().substring(0, 10);

/// The injected clock returns local wall time. Calendar arithmetic on day
/// labels avoids assuming local days are always 24 hours long.
class WorkoutRepository {
  WorkoutRepository(this._database,
      {required this.now, required this.nextSeed});
  final DatabaseService _database;
  final DateTime Function() now;
  final int Function() nextSeed;
  Database get _db => _database.db;

  Future<GymOverview> overview() => _db.transaction((tx) async {
        final open = await tx.query('workouts',
            columns: ['kind'], where: 'finished_at IS NULL');
        final kinds = open.map((row) => row['kind'] as String).toSet();
        final days = await tx.rawQuery('''
      SELECT DISTINCT start_day FROM workouts
      WHERE kind=? AND finished_at IS NOT NULL
    ''', [_daily]);
        final done = days.map((r) => r['start_day'] as String).toSet();
        final local = now();
        final today = DateTime.utc(local.year, local.month, local.day);
        const day = Duration(days: 1);
        final finishedToday = done.contains(_day(today));
        var cursor = finishedToday ? today : today.subtract(day);
        var streak = 0;
        while (done.contains(_day(cursor))) {
          streak++;
          cursor = cursor.subtract(day);
        }
        return GymOverview(
            levels: await _levels(tx),
            streak: streak,
            hasWorkout: kinds.contains(_daily),
            finishedToday: finishedToday,
            practicing: {
              for (final station in Station.values)
                if (kinds.contains(station.name)) station
            });
      });

  Future<Map<Station, int>> _levels(DatabaseExecutor db) async => {
        for (final row in await db.query('station_levels'))
          Station.values.byName(row['station'] as String): row['level'] as int,
      };

  /// Solo practice has a separate saved slot for each station. It shares
  /// progression with the workout and never earns a streak day.
  Future<Workout> start([Station? solo]) => _db.transaction((tx) async {
        final kind = solo?.name ?? _daily;
        final existing = await tx.query('workouts',
            where: 'kind=? AND finished_at IS NULL', whereArgs: [kind]);
        if (existing.isNotEmpty) return _read(tx, existing.single['id'] as int);
        final local = now();
        final initial = await _levels(tx);
        final id = await tx.insert('workouts', {
          'kind': kind,
          'start_day': _day(local),
          'started_at': local.millisecondsSinceEpoch,
          'initial_levels':
              jsonEncode({for (final s in Station.values) s.name: initial[s]}),
        });
        await _newRound(tx, id, 0, solo ?? workoutOrder.first);
        return _read(tx, id);
      });

  Future<void> _newRound(
      Transaction tx, int id, int position, Station station) async {
    final level = (await _levels(tx))[station]!;
    final seed = await _chooseSeed(tx, station, level);
    final puzzle = generatePuzzle(station, level, seed);
    await tx.insert('drill_attempts', {
      'workout_id': id,
      'position': position,
      'station': station.name,
      'level': level,
      'seed': seed,
      'item_key': puzzle.key,
      'started_at': now().millisecondsSinceEpoch,
    });
  }

  Future<int> _chooseSeed(Transaction tx, Station station, int level) async {
    final seed = nextSeed();
    final pool = switch (station) {
      Station.claim => ClaimPuzzle.pool(level).map((c) => c.name).toList(),
      Station.rule => RulePuzzle.pool(level).map((r) => r.name).toList(),
      _ => <String>[],
    };
    if (pool.isEmpty) {
      final recent = await tx.query('drill_attempts',
          columns: ['item_key'],
          where: 'station=?',
          whereArgs: [station.name],
          orderBy: 'id DESC',
          limit: 5);
      final used = recent.map((r) => r['item_key'] as String).toSet();
      final alternate = station == Station.estimate &&
          ((level >= 5 && level <= 6) || level >= 9);
      final last = used.firstOrNull;
      int? fresh;
      for (var i = 0; i < 32; i++) {
        // Neighboring seeds can give the same first random choice. Space
        // retries out to keep both methods available at mixed levels.
        final candidate = seed + i * 104729;
        final puzzle = generatePuzzle(station, level, candidate);
        if (used.contains(puzzle.key)) continue;
        fresh ??= candidate;
        if (alternate &&
            puzzle is Estimate &&
            last != null &&
            last.startsWith('${puzzle.kind.name}:')) {
          continue;
        }
        return candidate;
      }
      return fresh ?? seed;
    }
    // Select unseen first, then the least recently seen *in the current
    // neighborhood*. The adjusted seed also regenerates this exact item.
    final rows = await tx.rawQuery('''
      SELECT item_key, MAX(id) AS last_seen FROM drill_attempts
      WHERE station=? GROUP BY item_key
    ''', [station.name]);
    final seen = {for (final r in rows) r['item_key']: r['last_seen'] as int};
    var index = seed % pool.length;
    for (var i = 1; i < pool.length; i++) {
      final candidate = (seed + i) % pool.length;
      if ((seen[pool[candidate]] ?? 0) < (seen[pool[index]] ?? 0)) {
        index = candidate;
      }
    }
    return seed - seed % pool.length + index;
  }

  Future<Workout> _read(Transaction tx, int id) async {
    final run =
        (await tx.query('workouts', where: 'id=?', whereArgs: [id])).single;
    final rows = await tx.query('drill_attempts',
        where: 'workout_id=?', whereArgs: [id], orderBy: 'position');
    final last = rows.last;
    final level = last['level'] as int;
    final seed = last['seed'] as int;
    Station station(_Row row) =>
        Station.values.byName(row['station'] as String);
    final puzzle = generatePuzzle(station(last), level, seed);
    final initial = jsonDecode(run['initial_levels'] as String) as Map;
    return Workout(
      id: id,
      solo: run['kind'] == _daily
          ? null
          : Station.values.byName(run['kind'] as String),
      startDay: run['start_day'] as String,
      initialLevels: {
        for (final s in Station.values) s: initial[s.name] as int
      },
      finalLevels: run['finished_at'] == null ? const {} : await _levels(tx),
      results: [
        for (final row in rows)
          if (row['graded_at'] != null)
            RoundResult(
                station(row),
                row['passed'] == 1,
                row['level_before'] as int,
                row['level_after'] as int,
                (row['error_percent'] as num?)?.toDouble(),
                playedLevel: row['level'] as int),
      ],
      attemptId: last['id'] as int,
      position: last['position'] as int,
      level: level,
      seed: seed,
      puzzle: puzzle,
      draft: DrillDraft.read(puzzle, last['draft'] as String),
    );
  }

  Future<void> save(Workout workout) async {
    await _db.update('drill_attempts', {'draft': jsonEncode(workout.draft)},
        where: 'id=? AND graded_at IS NULL', whereArgs: [workout.attemptId]);
  }

  /// A reflection is editable, the graded answer is not.
  Future<void> markSlip(Workout workout, int? slip) async {
    if (workout.result?.passed != false || workout.draft is! HoldDraft) return;
    final draft = workout.draft as HoldDraft;
    await _db.update('drill_attempts',
        {'draft': jsonEncode(HoldDraft(draft.step, draft.entry, slip))},
        where: 'id=? AND passed=0', whereArgs: [workout.attemptId]);
  }

  Future<Workout> commit(Workout submitted) => _db.transaction((tx) async {
        final run = await _read(tx, submitted.id);
        if (run.attemptId != submitted.attemptId || run.result != null) {
          return run;
        }
        final draft = submitted.draft;
        final passed = draft.grade(run.puzzle);
        if (passed == null) throw StateError('Incomplete answer');
        final station = run.puzzle.station;
        final row = (await tx.query('station_levels',
                where: 'station=?', whereArgs: [station.name]))
            .single;
        final before = StationLevel(
            level: row['level'] as int,
            placing: row['placing'] == 1,
            onePass: row['one_pass'] == 1);
        final after = before.after(passed);
        final at = now().millisecondsSinceEpoch;
        // Draft, grade, progression and completion are one atomic write. Replays
        // of a button press and late autosaves cannot change a recorded answer.
        final changed = await tx.update(
            'drill_attempts',
            {
              'draft': jsonEncode(draft),
              'graded_at': at,
              'passed': passed ? 1 : 0,
              'level_before': before.level,
              'level_after': after.level,
              if (draft is EstimateDraft)
                'error_percent':
                    (run.puzzle as Estimate).percentOff(num.parse(draft.entry)),
            },
            where: 'id=? AND graded_at IS NULL',
            whereArgs: [run.attemptId]);
        if (changed == 1) {
          await tx.update(
              'station_levels',
              {
                'level': after.level,
                'placing': after.placing ? 1 : 0,
                'one_pass': after.onePass ? 1 : 0,
              },
              where: 'station=?',
              whereArgs: [station.name]);
          if (run.position + 1 == run.count) {
            await tx.update('workouts', {'finished_at': at},
                where: 'id=?', whereArgs: [run.id]);
          }
        }
        return _read(tx, run.id);
      });

  Future<Workout> advance(Workout previous) => _db.transaction((tx) async {
        final current = await _read(tx, previous.id);
        if (current.attemptId != previous.attemptId ||
            current.finished ||
            current.result == null) {
          return current;
        }
        final next = current.position + 1;
        await _newRound(tx, current.id, next, workoutOrder[next]);
        return _read(tx, current.id);
      });
}
