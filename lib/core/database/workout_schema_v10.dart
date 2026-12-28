import 'package:sqflite/sqflite.dart';

import '../drills/station.dart';

/// Additive only. sqflite wraps the entire upgrade in one transaction.
Future<void> addWorkoutSchemaV10(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE workouts (
      id INTEGER PRIMARY KEY,
      kind TEXT NOT NULL,
      start_day TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      finished_at INTEGER,
      initial_levels TEXT NOT NULL
    )
  ''');
  // One resumable workout and one independent practice slot per station.
  await db.execute('''
    CREATE UNIQUE INDEX one_open_run ON workouts(kind) WHERE finished_at IS NULL
  ''');
  await db.execute('''
    CREATE INDEX workout_days ON workouts(kind, start_day, finished_at)
  ''');
  await db.execute('''
    CREATE TABLE drill_attempts (
      id INTEGER PRIMARY KEY,
      workout_id INTEGER NOT NULL REFERENCES workouts(id),
      position INTEGER NOT NULL CHECK(position BETWEEN 0 AND 6),
      station TEXT NOT NULL,
      level INTEGER NOT NULL CHECK(level BETWEEN 1 AND 10),
      seed INTEGER NOT NULL,
      item_key TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      draft TEXT NOT NULL DEFAULT '{}',
      graded_at INTEGER,
      passed INTEGER CHECK(passed IN (0, 1)),
      level_before INTEGER,
      level_after INTEGER,
      error_percent REAL,
      UNIQUE(workout_id, position)
    )
  ''');
  await db.execute('''
    CREATE INDEX recent_drills ON drill_attempts(station, id DESC)
  ''');
  await db.execute('''
    CREATE TABLE station_levels (
      station TEXT PRIMARY KEY,
      level INTEGER NOT NULL CHECK(level BETWEEN 1 AND 10),
      placing INTEGER NOT NULL CHECK(placing IN (0, 1)),
      one_pass INTEGER NOT NULL CHECK(one_pass IN (0, 1))
    )
  ''');
  for (final station in Station.values) {
    await db.insert('station_levels', {
      'station': station.name,
      'level': const StationLevel().level,
      'placing': 1,
      'one_pass': 0,
    });
  }
}
