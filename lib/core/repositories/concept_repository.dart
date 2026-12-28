import '../database/database_service.dart';
import '../models/concept.dart';
import '../models/concept_relationship.dart';
import 'overlay_lookup.dart';

class ConceptRepository {
  final DatabaseService database;

  final String locale;

  const ConceptRepository(this.database, {this.locale = 'en'});

  Future<List<Concept>> getAll() async =>
      _localized(await database.getConcepts());

  Future<Concept?> getById(String id) async {
    final source = await database.getConcept(id);
    return source == null ? null : (await _localized([source])).single;
  }

  Future<List<Concept>> _localized(List<Concept> items) async {
    if (locale == 'en' || items.isEmpty) return items;
    final overlays = await database.getConceptOverlays(locale,
        id: items.length == 1 ? items.single.id : null);
    return items.map((item) {
      final overlay = overlayFor(
          id: item.id, locale: locale, overlays: overlays, source: item.toMap);
      return overlay?.translateConcept(item) ?? item;
    }).toList(growable: false);
  }

  Future<List<ConceptRelationship>> getRelationships() =>
      database.getConceptRelationships();

  Future<List<ConceptRelationship>> getRelationshipsFrom(String conceptId) =>
      database.getConceptRelationshipsFrom(conceptId);

  Future<List<ConceptRelationship>> getRelationshipsFor(String conceptId) =>
      database.getConceptRelationshipsFor(conceptId);
}
