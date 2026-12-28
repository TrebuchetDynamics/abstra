import 'package:ergo/core/database/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('review cascades are declared but SQLite foreign keys remain off',
      () async {
    final service = DatabaseService();
    await service.init(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    addTearDown(service.close);
    final db = service.db;
    final references =
        await db.rawQuery('PRAGMA foreign_key_list(review_history)');
    expect(references.map((row) => row['table']),
        unorderedEquals(['concepts', 'exercises']));
    expect(references.every((row) => row['on_delete'] == 'CASCADE'), isTrue);
    expect(
        (await db.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'], 0);
  });
}
