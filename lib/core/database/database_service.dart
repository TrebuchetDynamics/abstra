import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../content/content_overlay.dart';
import '../content/content_pack.dart';
import '../models/concept.dart';
import '../models/concept_relationship.dart';
import '../models/concept_mastery.dart';
import '../models/exercise.dart';
import '../models/review_response.dart';
import 'content_schema_v9.dart';
import 'seed_data.dart';
import 'workout_schema_v10.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  throw UnimplementedError('DatabaseService must be overridden in main.dart');
});

class DatabaseService {
  Database? _db;

  static const String _dbName = 'ergo_main.db';
  static const int _dbVersion = 10;

  Database get db {
    if (_db == null) throw Exception("Database not initialized");
    return _db!;
  }

  Future<void> init({String? path, DatabaseFactory? factory}) async {
    if (_db != null) return;

    final databasePath =
        path ?? join((await getApplicationDocumentsDirectory()).path, _dbName);

    if (factory == null) {
      _db = await openDatabase(
        databasePath,
        version: _dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } else {
      _db = await factory.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(
          version: _dbVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }
  }

  Future<void> close() async {
    final database = _db;
    _db = null;
    await database?.close();
  }

  /// For testing: allows injecting an in-memory database
  void setDatabase(Database database) {
    _db = database;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        accent_color TEXT NOT NULL,
        icon_name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE subjects (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE questions (
        id TEXT PRIMARY KEY,
        subject_id TEXT NOT NULL,
        text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        FOREIGN KEY (subject_id) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quiz_attempts (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        date INTEGER NOT NULL,
        score INTEGER NOT NULL,
        total_questions INTEGER NOT NULL,
        time_taken INTEGER NOT NULL,
        missed_question_ids TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE installed_dlc (
        catalog_id TEXT PRIMARY KEY,
        version REAL NOT NULL DEFAULT 1.0,
        installed_at INTEGER NOT NULL
      )
    ''');

    await _createAnswerLogTable(db);
    await _createConceptGraphTables(db);
    await _createExerciseTable(db);
    await _createConceptMasteryTable(db);
    await _createReviewHistoryTable(db);
    await _createContentPackTable(db);
    await addContentSchemaV9(db);
    await addWorkoutSchemaV10(db);

    // Hydrate the database with seed data
    await insertSeedData(db);
  }

  static Future<void> _createAnswerLogTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS answer_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        attempt_id TEXT NOT NULL,
        question_id TEXT NOT NULL,
        question_index INTEGER NOT NULL,
        selected_index INTEGER NOT NULL,
        correct_index INTEGER NOT NULL,
        is_correct INTEGER NOT NULL,
        time_ms INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> _createConceptGraphTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS concepts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        domains TEXT NOT NULL,
        difficulty INTEGER NOT NULL,
        summary TEXT NOT NULL,
        intuition TEXT NOT NULL DEFAULT '',
        canonical_example TEXT NOT NULL DEFAULT '',
        why_it_happens TEXT NOT NULL DEFAULT '',
        common_mistake TEXT NOT NULL DEFAULT '',
        applications TEXT NOT NULL DEFAULT '[]',
        tags TEXT NOT NULL DEFAULT '[]',
        pack_id TEXT NOT NULL DEFAULT 'core_reasoning'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS concept_relationships (
        source_concept_id TEXT NOT NULL,
        target_concept_id TEXT NOT NULL,
        type TEXT NOT NULL,
        pack_id TEXT NOT NULL DEFAULT 'core_reasoning',
        PRIMARY KEY (source_concept_id, target_concept_id, type),
        FOREIGN KEY (source_concept_id) REFERENCES concepts (id) ON DELETE CASCADE,
        FOREIGN KEY (target_concept_id) REFERENCES concepts (id) ON DELETE CASCADE
      )
    ''');
  }

  static Future<void> _createExerciseTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exercises (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        primary_concept_ids TEXT NOT NULL,
        secondary_concept_ids TEXT NOT NULL DEFAULT '[]',
        difficulty INTEGER NOT NULL,
        domains TEXT NOT NULL,
        prompt TEXT NOT NULL,
        choices TEXT NOT NULL DEFAULT '[]',
        answers TEXT NOT NULL DEFAULT '[]',
        explanation TEXT NOT NULL DEFAULT '',
        transfer_domains TEXT NOT NULL DEFAULT '[]',
        payload TEXT NOT NULL DEFAULT '{}',
        pack_id TEXT NOT NULL DEFAULT 'core_reasoning'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS exercise_concepts (
        exercise_id TEXT NOT NULL,
        concept_id TEXT NOT NULL,
        role TEXT NOT NULL,
        PRIMARY KEY (exercise_id, concept_id, role),
        FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE CASCADE,
        FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS index_exercise_concepts_concept
      ON exercise_concepts (concept_id, role)
    ''');
  }

  static Future<void> _createConceptMasteryTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS concept_mastery (
        concept_id TEXT PRIMARY KEY,
        exposure_count INTEGER NOT NULL DEFAULT 0,
        recognition_score REAL NOT NULL DEFAULT 0.0,
        discrimination_score REAL NOT NULL DEFAULT 0.0,
        application_score REAL NOT NULL DEFAULT 0.0,
        transfer_score REAL NOT NULL DEFAULT 0.0,
        retrieval_strength REAL NOT NULL DEFAULT 0.0,
        stability REAL NOT NULL DEFAULT 0.0,
        difficulty REAL NOT NULL DEFAULT 5.0,
        last_reviewed_at INTEGER,
        next_review_at INTEGER,
        lapses INTEGER NOT NULL DEFAULT 0,
        confidence_calibration REAL NOT NULL DEFAULT 0.0,
        confidence_observation_count INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS index_concept_mastery_next_review
      ON concept_mastery (next_review_at)
    ''');
  }

  static Future<void> _createReviewHistoryTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS review_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        exercise_id TEXT NOT NULL,
        concept_id TEXT NOT NULL,
        exercise_type TEXT NOT NULL,
        domain TEXT NOT NULL,
        exercise_difficulty INTEGER NOT NULL,
        correct INTEGER NOT NULL,
        response_latency_ms INTEGER NOT NULL,
        confidence REAL,
        reviewed_at INTEGER NOT NULL,
        FOREIGN KEY (exercise_id) REFERENCES exercises (id) ON DELETE CASCADE,
        FOREIGN KEY (concept_id) REFERENCES concepts (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS index_review_history_concept_date
      ON review_history (concept_id, reviewed_at DESC)
    ''');
  }

  static Future<void> _createContentPackTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS content_packs (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        version TEXT NOT NULL,
        schema_version INTEGER NOT NULL,
        locale TEXT NOT NULL,
        installed_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS installed_dlc (
          catalog_id TEXT PRIMARY KEY,
          version REAL NOT NULL DEFAULT 1.0,
          installed_at INTEGER NOT NULL
        )
      ''');
      await db.execute(
          "ALTER TABLE subjects ADD COLUMN description TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 3) {
      await _createAnswerLogTable(db);
    }
    if (oldVersion < 4) {
      await _createConceptGraphTables(db);
    }
    if (oldVersion < 5) {
      await _createExerciseTable(db);
    }
    if (oldVersion < 6) {
      await _createConceptMasteryTable(db);
    }
    if (oldVersion < 7) {
      if (oldVersion >= 6) {
        await db.execute('''
          ALTER TABLE concept_mastery
          ADD COLUMN confidence_observation_count INTEGER NOT NULL DEFAULT 0
        ''');
      }
      await _createReviewHistoryTable(db);
    }
    if (oldVersion < 8) {
      if (oldVersion >= 4) {
        await db.execute('''
          ALTER TABLE concept_relationships
          ADD COLUMN pack_id TEXT NOT NULL DEFAULT 'core_reasoning'
        ''');
      }
      await _createContentPackTable(db);
    }
    if (oldVersion < 9) {
      await addContentSchemaV9(db);
    }
    if (oldVersion < 10) {
      await addWorkoutSchemaV10(db);
    }
  }

  /// The magic DLC Engine: Attaches another SQLite DB and merges its contents into the main DB.
  Future<void> mergeDlcDatabase(String dlcDbPath) async {
    if (_db == null) throw Exception("Main database not initialized");

    // Sanitize path: replace single quotes to prevent SQL injection
    final safePath = dlcDbPath.replaceAll("'", "''");

    try {
      await db.execute("ATTACH DATABASE '$safePath' AS dlc");

      // Perform the merge inside a transaction for speed and safety
      await db.transaction((txn) async {
        await txn.execute(
            "INSERT OR IGNORE INTO main.categories (id, name, accent_color, icon_name) SELECT id, name, accent_color, icon_name FROM dlc.categories");
        await txn.execute(
            "INSERT OR IGNORE INTO main.subjects (id, category_id, name, description) SELECT id, category_id, name, description FROM dlc.subjects");
        await txn.execute(
            "INSERT OR IGNORE INTO main.questions (id, subject_id, text, options, correct_index) SELECT id, subject_id, text, options, correct_index FROM dlc.questions");
      });
    } finally {
      // Always detach safely
      await db.execute("DETACH DATABASE dlc");
    }
  }

  Future<void> upsertConcept(Concept concept) =>
      db.transaction((txn) => _upsertSource(txn, 'concepts', concept.toMap()));

  Future<Concept?> getConcept(String id) async {
    final rows = await db.query(
      'active_concepts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Concept.fromMap(rows.first);
  }

  Future<List<Concept>> getConcepts() async {
    final rows = await db.query('active_concepts', orderBy: 'difficulty, name');
    return rows.map(Concept.fromMap).toList(growable: false);
  }

  Future<void> upsertConceptRelationship(
    ConceptRelationship relationship,
  ) async {
    await db.insert(
      'concept_relationships',
      relationship.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ConceptRelationship>> getConceptRelationships() async {
    final rows = await db.query(
      'active_relationships',
      orderBy: 'type, source_concept_id, target_concept_id',
    );
    return rows.map(ConceptRelationship.fromMap).toList(growable: false);
  }

  Future<List<ConceptRelationship>> getConceptRelationshipsFrom(
    String conceptId,
  ) async {
    final rows = await db.query(
      'active_relationships',
      where: 'source_concept_id = ?',
      whereArgs: [conceptId],
      orderBy: 'type, target_concept_id',
    );
    return rows.map(ConceptRelationship.fromMap).toList(growable: false);
  }

  Future<List<ConceptRelationship>> getConceptRelationshipsFor(
    String conceptId,
  ) async {
    final rows = await db.query(
      'active_relationships',
      where: 'source_concept_id = ? OR target_concept_id = ?',
      whereArgs: [conceptId, conceptId],
      orderBy: 'type, source_concept_id, target_concept_id',
    );
    return rows.map(ConceptRelationship.fromMap).toList(growable: false);
  }

  Future<void> upsertConceptMastery(ConceptMastery mastery) async {
    await db.insert(
      'concept_mastery',
      mastery.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ConceptMastery?> getConceptMastery(String conceptId) async {
    final rows = await db.query(
      'concept_mastery',
      where: 'concept_id = ?',
      whereArgs: [conceptId],
      limit: 1,
    );
    return rows.isEmpty ? null : ConceptMastery.fromMap(rows.first);
  }

  Future<List<ConceptMastery>> getConceptMasteries() async {
    final rows = await db.query('concept_mastery',
        where: 'concept_id IN (SELECT id FROM active_concepts)',
        orderBy: 'concept_id');
    return rows.map(ConceptMastery.fromMap).toList(growable: false);
  }

  Future<List<ConceptMastery>> getDueConceptMasteries({
    required DateTime asOf,
    int? limit,
  }) async {
    final rows = await db.query(
      'concept_mastery',
      where: 'next_review_at IS NOT NULL AND next_review_at <= ? '
          'AND concept_id NOT IN (SELECT id FROM concepts WHERE retired = 1)',
      whereArgs: [asOf.millisecondsSinceEpoch],
      orderBy: 'next_review_at, concept_id',
      limit: limit,
    );
    return rows.map(ConceptMastery.fromMap).toList(growable: false);
  }

  Future<void> recordReview(
    ReviewResponse response,
    ConceptMastery mastery,
  ) async {
    if (response.conceptId != mastery.conceptId) {
      throw ArgumentError('Review and mastery concepts must match');
    }

    await db.transaction((transaction) async {
      final names = await transaction.query('concepts',
          columns: ['name'], where: 'id = ?', whereArgs: [response.conceptId]);
      await transaction.insert('review_history', {
        ...response.toMap(),
        'concept_name': names.firstOrNull?['name'],
      });
      await transaction.insert(
        'concept_mastery',
        mastery.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<List<ReviewResponse>> getReviewHistory(String conceptId) async {
    final rows = await db.query(
      'review_history',
      where: 'concept_id = ?',
      whereArgs: [conceptId],
      orderBy: 'reviewed_at DESC, id DESC',
    );
    return rows.map(ReviewResponse.fromMap).toList(growable: false);
  }

  Future<List<ReviewResponse>> getReviewHistoryAll() async {
    final rows = await db.query(
      'review_history',
      orderBy: 'reviewed_at DESC, id DESC',
    );
    return rows.map(ReviewResponse.fromMap).toList(growable: false);
  }

  /// Active progress excludes retired exercises and concepts. The two
  /// history queries above deliberately keep all historical observations.
  Future<List<ReviewResponse>> getActiveReviewHistory() async {
    final rows = await db.rawQuery('''
      SELECT h.* FROM review_history h
      JOIN active_concepts c ON c.id = h.concept_id
      JOIN active_exercises e ON e.id = h.exercise_id
      ORDER BY h.reviewed_at DESC, h.id DESC
    ''');
    return rows.map(ReviewResponse.fromMap).toList(growable: false);
  }

  // Update in place. SQLite REPLACE deletes the old row, and an ID owned by
  // another pack must fail the transaction instead of changing ownership.
  Future<void> _upsertSource(
    Transaction txn,
    String table,
    Map<String, Object?> values,
  ) async {
    final active = {...values, 'retired': 0};
    final updated = await txn.update(
      table,
      active,
      where: 'id = ? AND pack_id = ?',
      whereArgs: [values['id'], values['pack_id']],
    );
    if (updated == 0) await txn.insert(table, active);
  }

  Future<void> upsertExercise(Exercise exercise) =>
      db.transaction((txn) => _saveExercise(txn, exercise));

  Future<void> _saveExercise(Transaction txn, Exercise exercise) async {
    await _upsertSource(txn, 'exercises', exercise.toMap());
    await txn.delete('exercise_concepts',
        where: 'exercise_id = ?', whereArgs: [exercise.id]);
    for (final entry in {
      'primary': exercise.primaryConceptIds,
      'secondary': exercise.secondaryConceptIds,
    }.entries) {
      for (final id in entry.value) {
        await txn.insert('exercise_concepts', {
          'exercise_id': exercise.id,
          'concept_id': id,
          'role': entry.key,
        });
      }
    }
  }

  Future<Exercise?> getExercise(String id) async {
    final rows = await db.query(
      'active_exercises',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Exercise.fromMap(rows.first);
  }

  Future<List<Exercise>> getExercises() async {
    final rows = await db.query(
      'active_exercises',
      orderBy: 'difficulty, id',
    );
    return rows.map(Exercise.fromMap).toList(growable: false);
  }

  Future<List<Exercise>> getExercisesForConcept(String conceptId) async {
    final rows = await db.rawQuery('''
      SELECT exercises.*
      FROM active_exercises exercises
      INNER JOIN exercise_concepts
        ON exercise_concepts.exercise_id = exercises.id
      WHERE exercise_concepts.concept_id = ?
      ORDER BY exercises.difficulty, exercises.id
    ''', [conceptId]);
    return rows.map(Exercise.fromMap).toList(growable: false);
  }

  Future<Map<String, ContentOverlay>> getConceptOverlays(String locale,
          {String? id}) =>
      _getOverlays('concept', locale, id);

  Future<Map<String, ContentOverlay>> getExerciseOverlays(String locale,
          {String? id}) =>
      _getOverlays('exercise', locale, id);

  Future<Map<String, ContentOverlay>> _getOverlays(
      String entity, String locale, String? id) async {
    final rows = await db.rawQuery('''
      SELECT ${entity}_id AS item_id, locale, source_hash, review, fields
      FROM ${entity}_translations WHERE locale = ?
      ${id == null ? '' : 'AND ${entity}_id = ?'}
    ''', [locale, if (id != null) id]);
    return {
      for (final row in rows)
        row['item_id'] as String: ContentOverlay.fromMap(row)
    };
  }

  Future<void> _replaceOverlays(
    Transaction txn,
    String packId,
    String entity,
    Set<String> incomingIds,
    List<ContentOverlay> overlays,
  ) async {
    // Keep translations of retired items for historical lookup. An item
    // that returns gets only the current edition's translations.
    await txn.delete('${entity}_translations',
        where:
            '${entity}_id IN (SELECT id FROM ${entity}s WHERE pack_id = ? AND retired = 0)',
        whereArgs: [packId]);
    for (final overlay in overlays) {
      if (!incomingIds.contains(overlay.id)) {
        throw ArgumentError('Overlay outside pack $packId: ${overlay.id}');
      }
      await txn.insert('${entity}_translations', {
        '${entity}_id': overlay.id,
        ...overlay.toMap(),
      });
    }
  }

  Future<void> installContentPack(ContentPack pack) async {
    final packId = pack.manifest.id;
    final ownsAllContent =
        pack.concepts.every((concept) => concept.packId == packId) &&
            pack.relationships
                .every((relationship) => relationship.packId == packId) &&
            pack.exercises.every((exercise) => exercise.packId == packId);
    if (!ownsAllContent) {
      throw ArgumentError(
          'Every content item must belong to the manifest pack');
    }

    await db.transaction((txn) async {
      // Only incoming IDs are reactivated. Readers see the previous pack
      // until the source, relationships, overlays and version all commit.
      for (final table in ['concepts', 'exercises']) {
        await txn.update(table, {'retired': 1},
            where: 'pack_id = ?', whereArgs: [packId]);
      }
      for (final concept in pack.concepts) {
        await _upsertSource(txn, 'concepts', concept.toMap());
      }
      for (final exercise in pack.exercises) {
        await _saveExercise(txn, exercise);
      }

      await txn.delete('concept_relationships',
          where: 'pack_id = ?', whereArgs: [packId]);
      for (final relationship in pack.relationships) {
        await txn.insert('concept_relationships', relationship.toMap());
      }

      await _replaceOverlays(txn, packId, 'concept',
          pack.concepts.map((item) => item.id).toSet(), pack.conceptOverlays);
      await _replaceOverlays(txn, packId, 'exercise',
          pack.exercises.map((item) => item.id).toSet(), pack.exerciseOverlays);

      final manifestValues = {
        'id': packId,
        'name': pack.manifest.name,
        'version': pack.manifest.version,
        'schema_version': pack.manifest.schemaVersion,
        'locale': pack.manifest.locale,
        'installed_at': DateTime.now().millisecondsSinceEpoch,
      };
      final updated = await txn.update('content_packs', manifestValues,
          where: 'id = ?', whereArgs: [packId]);
      if (updated == 0) await txn.insert('content_packs', manifestValues);
    });
  }

  Future<String?> getInstalledContentPackVersion(String packId) async {
    final rows = await db.query(
      'content_packs',
      columns: ['version'],
      where: 'id = ?',
      whereArgs: [packId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['version'] as String;
  }

  /// Tracks that a DLC catalog item was installed
  Future<void> markDlcInstalled(String catalogId, double version) async {
    await db.insert(
      'installed_dlc',
      {
        'catalog_id': catalogId,
        'version': version,
        'installed_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Returns the set of installed DLC catalog IDs
  Future<Set<String>> getInstalledDlcIds() async {
    final maps = await db.query('installed_dlc');
    return maps.map((m) => m['catalog_id'] as String).toSet();
  }
}
