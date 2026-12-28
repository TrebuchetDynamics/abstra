import '../database/database_service.dart';
import '../models/concept_mastery.dart';

class MasteryRepository {
  final DatabaseService database;

  const MasteryRepository(this.database);

  Future<List<ConceptMastery>> getAll() => database.getConceptMasteries();

  Future<ConceptMastery?> getByConceptId(String conceptId) =>
      database.getConceptMastery(conceptId);

  Future<List<ConceptMastery>> getDue({
    required DateTime asOf,
    int? limit,
  }) =>
      database.getDueConceptMasteries(asOf: asOf, limit: limit);
}
