import 'dart:io';

import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/bundled_curriculum_bootstrapper.dart';
import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef Snapshot = Map<String, List<Map<String, Object?>>>;

Future<Snapshot> _snapshot(Database db) async {
  final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'");
  return {
    for (final table in tables)
      table['name'] as String:
          await db.query(table['name'] as String, orderBy: 'rowid'),
  };
}

Future<void> _verifyRows(Database db, Snapshot before) async {
  for (final entry in before.entries) {
    expect(entry.value, isNotEmpty, reason: entry.key);
    final rows = await db.query(entry.key,
        columns: entry.value.first.keys.toList(), orderBy: 'rowid');
    expect(rows, entry.value, reason: entry.key);
  }
  expect((await db.rawQuery('PRAGMA integrity_check')).single.values, ['ok']);
  expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  expect((await db.rawQuery('PRAGMA foreign_keys')).single.values, [0]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late String path;
  late Database old;
  late Snapshot before;
  late DatabaseService service;

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('abstra_upgrade_');
    path = '${directory.path}/fixture.db';
    old = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 8,
          onCreate: (db, _) async {
            final fixture =
                await File('test/fixtures/schema_8.sql').readAsString();
            for (final sql in fixture.split(';')) {
              if (sql.trim().isNotEmpty) await db.execute(sql);
            }
          },
        ));
    service = DatabaseService();
    addTearDown(() async {
      if (old.isOpen) await old.close();
      await service.close();
      await directory.delete(recursive: true);
    });
    expect(await old.getVersion(), 8);
    before = await _snapshot(old);
    expect(before, hasLength(13));
  });

  test('v8 upgrade keeps every stored value through reopen and pack refresh',
      () async {
    await old.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    expect(await service.db.getVersion(), 10);
    expect(await service.db.query('station_levels'), hasLength(4));
    await _verifyRows(service.db, before);
    expect(await service.getConcepts(), hasLength(2));
    expect(await service.getExercises(), hasLength(2));
    expect((await service.getReviewHistoryAll()).map((r) => r.conceptName),
        ['Probability', 'Abstraction', 'Abstraction']);
    for (final table in ['concept_translations', 'exercise_translations']) {
      expect(await service.db.query(table), isEmpty);
    }

    await BundledCurriculumBootstrapper(
            database: service,
            loader: BundledContentPackLoader(bundle: rootBundle))
        .ensureInstalled();
    await service.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    await _verifyRows(service.db, {
      for (final key in [
        'concept_mastery',
        'review_history',
        'categories',
        'subjects',
        'questions',
        'quiz_attempts',
        'answer_log',
        'installed_dlc'
      ])
        key: before[key]!,
    });
    expect((await service.getReviewHistoryAll()).map((r) => r.confidence),
        [null, 0.75, 0.25]);
    expect((await service.getConceptMastery('abstraction'))?.lapses, 1);
    expect(await service.getExercises(), hasLength(412));
  });

  test('v8 reviews survive removal, a cold reopen and reactivation', () async {
    await old.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    await service.installContentPack(ContentPack(
      manifest: const ContentPackManifest(
          id: 'core_reasoning',
          name: 'Core Reasoning',
          version: 'partial',
          schemaVersion: 1),
      concepts: [(await service.getConcept('probability'))!],
      exercises: const [],
      relationships: const [],
    ));
    await service.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    expect(await service.getConcept('abstraction'), isNull);
    expect(await service.getExercise('abstraction_software_001'), isNull);
    expect(await service.getActiveReviewHistory(), isEmpty);
    expect(
        (await service.getReviewHistory('abstraction'))
            .map((r) => r.conceptName),
        ['Abstraction', 'Abstraction']);
    expect((await service.getConceptMastery('abstraction'))?.exposureCount, 2);
    await BundledCurriculumBootstrapper(
            database: service,
            loader: BundledContentPackLoader(bundle: rootBundle))
        .ensureInstalled();
    await service.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    expect((await service.getConcept('abstraction'))?.name, 'Abstraction');
    expect(await service.getExercise('abstraction_software_001'), isNotNull);
    expect(await service.getActiveReviewHistory(), hasLength(3));
    await _verifyRows(service.db, {
      for (final key in [
        'review_history',
        'concept_mastery',
        'quiz_attempts',
        'answer_log'
      ])
        key: before[key]!,
    });
  });

  test('a failed migration rolls back the entire upgrade and can retry',
      () async {
    await old.execute('''
      CREATE TRIGGER interrupt_upgrade BEFORE UPDATE ON review_history
      BEGIN SELECT RAISE(ABORT, 'interrupted upgrade'); END
    ''');
    await old.close();
    await expectLater(service.init(path: path, factory: databaseFactoryFfi),
        throwsA(isA<DatabaseException>()));
    old = await databaseFactoryFfi.openDatabase(path);
    expect(await old.getVersion(), 8);
    expect(await _snapshot(old), before);
    await old.execute('DROP TRIGGER interrupt_upgrade');
    await old.close();
    await service.init(path: path, factory: databaseFactoryFfi);
    await _verifyRows(service.db, before);
  });
}
