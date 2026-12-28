import '../database/database_service.dart';
import '../models/concept.dart';
import '../models/concept_relationship.dart';

class ConceptRepository {
  final DatabaseService database;

  const ConceptRepository(this.database);

  Future<List<Concept>> getAll() => database.getConcepts();

  Future<Concept?> getById(String id) => database.getConcept(id);

  Future<List<ConceptRelationship>> getRelationships() =>
      database.getConceptRelationships();

  Future<List<ConceptRelationship>> getRelationshipsFrom(String conceptId) =>
      database.getConceptRelationshipsFrom(conceptId);

  Future<List<ConceptRelationship>> getRelationshipsFor(String conceptId) =>
      database.getConceptRelationshipsFor(conceptId);
}
