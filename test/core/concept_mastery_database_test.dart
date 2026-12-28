import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<DatabaseService> openService() async {
    final service = DatabaseService();
    await service.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(service.close);
    return service;
  }

  test('initialization creates multidimensional concept mastery storage',
      () async {
    final service = await openService();

    final rows = await service.db.query(
      'sqlite_master',
      columns: ['name'],
      where: 'type = ? AND name = ?',
      whereArgs: ['table', 'concept_mastery'],
    );

    expect(rows, hasLength(1));
  });

  test('multidimensional mastery round-trips through local storage', () async {
    final service = await openService();
    final mastery = ConceptMastery(
      conceptId: 'regression_to_mean',
      exposureCount: 12,
      recognitionScore: 0.82,
      discriminationScore: 0.61,
      applicationScore: 0.54,
      transferScore: 0.43,
      retrievalStrength: 0.76,
      stability: 8.5,
      difficulty: 4.2,
      lastReviewedAt: DateTime.utc(2026, 7, 1, 12),
      nextReviewAt: DateTime.utc(2026, 7, 9, 12),
      lapses: 2,
      confidenceCalibration: 0.08,
      confidenceObservationCount: 7,
    );

    await service.upsertConceptMastery(mastery);
    final stored = await service.getConceptMastery(mastery.conceptId);

    expect(stored?.conceptId, mastery.conceptId);
    expect(stored?.exposureCount, mastery.exposureCount);
    expect(stored?.recognitionScore, mastery.recognitionScore);
    expect(stored?.discriminationScore, mastery.discriminationScore);
    expect(stored?.applicationScore, mastery.applicationScore);
    expect(stored?.transferScore, mastery.transferScore);
    expect(stored?.retrievalStrength, mastery.retrievalStrength);
    expect(stored?.stability, mastery.stability);
    expect(stored?.difficulty, mastery.difficulty);
    expect(stored?.lastReviewedAt, mastery.lastReviewedAt);
    expect(stored?.nextReviewAt, mastery.nextReviewAt);
    expect(stored?.lapses, mastery.lapses);
    expect(stored?.confidenceCalibration, mastery.confidenceCalibration);
    expect(
      stored?.confidenceObservationCount,
      mastery.confidenceObservationCount,
    );
  });

  test('due reviews exclude future and unscheduled concepts', () async {
    final service = await openService();
    final asOf = DateTime.utc(2026, 7, 10, 12);

    await service.upsertConceptMastery(ConceptMastery(
      conceptId: 'due_concept',
      nextReviewAt: DateTime.utc(2026, 7, 8),
    ));
    await service.upsertConceptMastery(ConceptMastery(
      conceptId: 'future_concept',
      nextReviewAt: DateTime.utc(2026, 7, 11),
    ));
    await service.upsertConceptMastery(const ConceptMastery(
      conceptId: 'unseen_concept',
    ));

    final due = await service.getDueConceptMasteries(asOf: asOf);

    expect(due.map((mastery) => mastery.conceptId), ['due_concept']);
  });
}
