import '../../core/models/concept.dart';
import '../../core/models/concept_relationship.dart';
import '../../core/models/exercise.dart';

enum UniversalSearchResultKind { concept, relatedConcept, exercise }

class UniversalSearchResult {
  final UniversalSearchResultKind kind;
  final Concept concept;
  final Exercise? exercise;
  final ConceptRelationship? relationship;
  final int score;

  const UniversalSearchResult({
    required this.kind,
    required this.concept,
    this.exercise,
    this.relationship,
    required this.score,
  });
}

class UniversalSearchEngine {
  const UniversalSearchEngine();

  List<UniversalSearchResult> search({
    required String query,
    required List<Concept> concepts,
    required List<ConceptRelationship> relationships,
    required List<Exercise> exercises,
    int limit = 30,
  }) {
    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty || limit <= 0) return const [];

    final conceptById = {for (final concept in concepts) concept.id: concept};
    final directConceptIds = <String>{};
    final results = <UniversalSearchResult>[];

    for (final concept in concepts) {
      final score = _matchScore(
        normalizedQuery,
        title: concept.name,
        body: [
          concept.id,
          concept.summary,
          concept.intuition,
          concept.canonicalExample,
          concept.whyItHappens,
          concept.commonMistake,
          ...concept.domains,
          ...concept.applications,
          ...concept.tags,
        ].join(' '),
      );
      if (score == 0) continue;
      directConceptIds.add(concept.id);
      results.add(
        UniversalSearchResult(
          kind: UniversalSearchResultKind.concept,
          concept: concept,
          score: score + 20,
        ),
      );
    }

    final relatedIds = <String>{};
    for (final relationship in relationships) {
      String? relatedId;
      if (directConceptIds.contains(relationship.sourceConceptId)) {
        relatedId = relationship.targetConceptId;
      } else if (directConceptIds.contains(relationship.targetConceptId)) {
        relatedId = relationship.sourceConceptId;
      }
      if (relatedId == null ||
          directConceptIds.contains(relatedId) ||
          !relatedIds.add(relatedId)) {
        continue;
      }
      final concept = conceptById[relatedId];
      if (concept == null) continue;
      results.add(
        UniversalSearchResult(
          kind: UniversalSearchResultKind.relatedConcept,
          concept: concept,
          relationship: relationship,
          score: 45,
        ),
      );
    }

    for (final exercise in exercises) {
      final linkedConceptIds = {
        ...exercise.primaryConceptIds,
        ...exercise.secondaryConceptIds,
      };
      final concept = exercise.primaryConceptIds
          .map((id) => conceptById[id])
          .whereType<Concept>()
          .firstOrNull;
      if (concept == null) continue;
      final linkedNames =
          linkedConceptIds.map((id) => conceptById[id]?.name ?? id).join(' ');
      var score = _matchScore(
        normalizedQuery,
        title: exercise.prompt,
        body: [
          exercise.id,
          exercise.type.storageValue,
          linkedNames,
          ...exercise.domains,
          ...exercise.transferDomains,
        ].join(' '),
      );
      if (score == 0 && linkedConceptIds.any(directConceptIds.contains)) {
        score = 35;
      }
      if (score == 0) continue;
      results.add(
        UniversalSearchResult(
          kind: UniversalSearchResultKind.exercise,
          concept: concept,
          exercise: exercise,
          score: score,
        ),
      );
    }

    results.sort((left, right) {
      final score = right.score.compareTo(left.score);
      if (score != 0) return score;
      final kind = left.kind.index.compareTo(right.kind.index);
      if (kind != 0) return kind;
      return left.concept.name.compareTo(right.concept.name);
    });
    return List.unmodifiable(results.take(limit));
  }
}

int _matchScore(String query, {required String title, required String body}) {
  final normalizedTitle = _normalize(title);
  final normalizedBody = _normalize('$title $body');
  if (normalizedTitle == query) return 120;
  if (normalizedTitle.startsWith(query)) return 105;
  if (normalizedTitle.contains(query)) return 90;
  if (normalizedBody.contains(query)) return 70;
  final terms = query.split(' ');
  if (terms.every(normalizedBody.contains)) return 55;
  return 0;
}

String _normalize(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r'[_\-]+'), ' ')
      .replaceAll(RegExp(r'[^a-z0-9% ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
