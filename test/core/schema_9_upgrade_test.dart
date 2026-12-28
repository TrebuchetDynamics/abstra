import 'dart:io';

import 'package:ergo/core/database/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  for (final failFirst in [false, true]) {
    test(
        'v9 preserves all tables, translations and retired items, rollback=$failFirst',
        () async {
      final temp = await Directory.systemTemp.createTemp('abstra_v9_');
      final path = '${temp.path}/v9.db';
      final db = DatabaseService();
      addTearDown(() async {
        await db.close();
        await temp.delete(recursive: true);
      });
      final factory = databaseFactoryFfi;
      final old = await factory.openDatabase(path,
          options: OpenDatabaseOptions(
            version: 9,
            onCreate: (db, _) async {
              for (final file in ['schema_8', 'schema_9_delta']) {
                final contents =
                    File('test/fixtures/$file.sql').readAsStringSync();
                for (final sql in contents.split(';')) {
                  if (sql.trim().isNotEmpty) await db.execute(sql);
                }
              }
            },
          ));
      final tables = await old.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'");
      final snapshots = {
        for (final row in tables)
          row['name'] as String:
              await old.query(row['name'] as String, orderBy: 'rowid'),
      };
      expect(snapshots, hasLength(15));
      if (failFirst) {
        // Fail on the last CREATE so a partial migration would be visible.
        await old.execute('CREATE TABLE station_levels (unexpected INTEGER)');
      }
      await old.close();
      if (failFirst) {
        await expectLater(db.init(path: path, factory: factory),
            throwsA(isA<DatabaseException>()));
        final rolledBack = await factory.openDatabase(path);
        expect(await rolledBack.getVersion(), 9);
        expect(
            await rolledBack.rawQuery(
                "SELECT name FROM sqlite_master WHERE name IN ('workouts','drill_attempts','one_open_run')"),
            isEmpty);
        await rolledBack.execute('DROP TABLE station_levels');
        await rolledBack.close();
      }
      await db.init(path: path, factory: factory);
      await db.close();
      await db.init(path: path, factory: factory);
      expect(await db.db.getVersion(), 10);
      for (final entry in snapshots.entries) {
        expect(await db.db.query(entry.key, orderBy: 'rowid'), entry.value,
            reason: entry.key);
      }
      expect(await db.getConcept('probability'), isNull);
      expect(await db.getReviewHistoryAll(), hasLength(3));
      expect(await db.db.query('workouts'), isEmpty);
      expect(await db.db.query('drill_attempts'), isEmpty);
      final levels = await db.db.query('station_levels');
      expect(levels, hasLength(4));
      expect(
          levels.every((row) =>
              row['level'] == 2 && row['placing'] == 1 && row['one_pass'] == 0),
          isTrue);
      expect(await db.db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect((await db.db.rawQuery('PRAGMA foreign_keys')).single.values.single,
          0);
      expect(
          (await db.db.rawQuery('PRAGMA integrity_check')).single.values.single,
          'ok');
    });
  }
}
