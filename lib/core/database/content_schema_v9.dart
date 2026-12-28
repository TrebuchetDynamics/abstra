import 'package:sqflite/sqflite.dart';

/// Called inside sqflite's create/upgrade transaction, after the v8 tables.
/// Source rows stay in place so historical IDs can always be resolved.
Future<void> addContentSchemaV9(DatabaseExecutor db) async {
  for (final entity in ['concept', 'exercise']) {
    await db.execute('''
      ALTER TABLE ${entity}s ADD COLUMN retired INTEGER NOT NULL DEFAULT 0
      CHECK (retired IN (0, 1))
    ''');
    await db.execute('''
      CREATE TABLE ${entity}_translations (
        ${entity}_id TEXT NOT NULL REFERENCES ${entity}s (id),
        locale TEXT NOT NULL,
        source_hash TEXT NOT NULL,
        review TEXT NOT NULL CHECK (review IN ('pending', 'reviewed')),
        fields TEXT NOT NULL,
        PRIMARY KEY (${entity}_id, locale)
      )
    ''');
  }

  // A later edition may change the concept's name. Capture it while we can.
  await db.execute('ALTER TABLE review_history ADD COLUMN concept_name TEXT');
  await db.execute('''
    UPDATE review_history SET concept_name = (
      SELECT name FROM concepts WHERE id = review_history.concept_id
    )
  ''');

  await db.execute('CREATE VIEW active_concepts AS '
      'SELECT * FROM concepts WHERE retired = 0');
  await db.execute('''
    CREATE VIEW active_relationships AS
    SELECT r.* FROM concept_relationships r
    JOIN active_concepts s ON s.id = r.source_concept_id
    JOIN active_concepts t ON t.id = r.target_concept_id
  ''');

  // A concept ID can also be a distractor with no exercise_concepts link.
  // Match the complete quoted slug in the JSON array, including on Android
  // SQLite versions without the JSON extension.
  await db.execute('CREATE INDEX index_concepts_retired ON concepts(retired)');
  await db.execute('''
    CREATE VIEW active_exercises AS
    SELECT e.* FROM exercises e WHERE e.retired = 0
    AND NOT EXISTS (
      SELECT 1 FROM exercise_concepts link
      JOIN concepts c ON c.id = link.concept_id
      WHERE link.exercise_id = e.id AND c.retired = 1
    )
    AND NOT EXISTS (
      SELECT 1 FROM concepts c WHERE c.retired = 1
      AND instr(e.choices, '"' || c.id || '"') > 0
    )
  ''');
}
