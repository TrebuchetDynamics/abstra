import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('upgrading a version 3 database preserves quiz attempts', () async {
    final directory = await Directory.systemTemp.createTemp('ergo_migration_');
    final databasePath = '${directory.path}/ergo_main.db';
    final attemptDate = DateTime.utc(2026, 10, 7).millisecondsSinceEpoch;
    final priorDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE categories (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              accent_color TEXT NOT NULL,
              icon_name TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE subjects (
              id TEXT PRIMARY KEY,
              category_id TEXT NOT NULL,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT ''
            )
          ''');
          await database.execute('''
            CREATE TABLE questions (
              id TEXT PRIMARY KEY,
              subject_id TEXT NOT NULL,
              text TEXT NOT NULL,
              options TEXT NOT NULL,
              correct_index INTEGER NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE quiz_attempts (
              id TEXT PRIMARY KEY,
              category_id TEXT NOT NULL,
              date INTEGER NOT NULL,
              score INTEGER NOT NULL,
              total_questions INTEGER NOT NULL,
              time_taken INTEGER NOT NULL,
              missed_question_ids TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE installed_dlc (
              catalog_id TEXT PRIMARY KEY,
              version REAL NOT NULL DEFAULT 1.0,
              installed_at INTEGER NOT NULL
            )
          ''');
          await database.insert('categories', {
            'id': 'category_history',
            'name': 'History',
            'accent_color': '#123456',
            'icon_name': 'history',
          });
          await database.insert('quiz_attempts', {
            'id': 'attempt_from_v3',
            'category_id': 'category_history',
            'date': attemptDate,
            'score': 7,
            'total_questions': 9,
            'time_taken': 83,
            'missed_question_ids': '["question_2","question_8"]',
          });
        },
      ),
    );
    await priorDatabase.close();

    final service = DatabaseService();
    try {
      await service.init(path: databasePath, factory: databaseFactoryFfi);

      final attempts = await service.db.query(
        'quiz_attempts',
        where: 'id = ?',
        whereArgs: ['attempt_from_v3'],
      );

      expect(attempts, hasLength(1));
      expect(attempts.single, {
        'id': 'attempt_from_v3',
        'category_id': 'category_history',
        'date': attemptDate,
        'score': 7,
        'total_questions': 9,
        'time_taken': 83,
        'missed_question_ids': '["question_2","question_8"]',
      });
    } finally {
      await service.close();
      await directory.delete(recursive: true);
    }
  });
}
