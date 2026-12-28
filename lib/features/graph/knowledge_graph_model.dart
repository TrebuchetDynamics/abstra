import '../../core/models/concept.dart';
import '../../core/models/concept_mastery.dart';
import '../../core/models/concept_relationship.dart';

enum KnowledgeNodeStatus { unseen, learning, mastered, due }

class KnowledgeGraphNode {
  final Concept concept;
  final ConceptMastery? mastery;
  final KnowledgeNodeStatus status;
  final bool isLocked;

  const KnowledgeGraphNode({
    required this.concept,
    required this.mastery,
    required this.status,
    required this.isLocked,
  });
}

class KnowledgeGraphData {
  final List<KnowledgeGraphNode> nodes;
  final List<ConceptRelationship> relationships;
  final List<String> domains;

  KnowledgeGraphData._({
    required List<KnowledgeGraphNode> nodes,
    required List<ConceptRelationship> relationships,
    required List<String> domains,
  })  : nodes = List.unmodifiable(nodes),
        relationships = List.unmodifiable(relationships),
        domains = List.unmodifiable(domains);

  factory KnowledgeGraphData.build({
    required List<Concept> concepts,
    required List<ConceptRelationship> relationships,
    required List<ConceptMastery> masteries,
    required DateTime now,
  }) {
    final masteryById = {
      for (final mastery in masteries) mastery.conceptId: mastery,
    };
    final prerequisites = <String, List<String>>{};
    for (final relationship in relationships) {
      if (relationship.type != ConceptRelationshipType.requires) continue;
      prerequisites
          .putIfAbsent(relationship.sourceConceptId, () => [])
          .add(relationship.targetConceptId);
    }

    final nodes = concepts.map((concept) {
      final mastery = masteryById[concept.id];
      final status = _statusFor(mastery, now);
      final isLocked = (prerequisites[concept.id] ?? const <String>[]).any(
        (prerequisiteId) {
          final prerequisite = masteryById[prerequisiteId];
          return prerequisite == null || prerequisite.overallScore < 0.6;
        },
      );
      return KnowledgeGraphNode(
        concept: concept,
        mastery: mastery,
        status: status,
        isLocked: isLocked,
      );
    }).toList(growable: false);
    final domains =
        concepts.expand((concept) => concept.domains).toSet().toList()..sort();
    return KnowledgeGraphData._(
      nodes: nodes,
      relationships: relationships,
      domains: domains,
    );
  }

  KnowledgeGraphNode node(String conceptId) {
    return nodes.firstWhere(
      (node) => node.concept.id == conceptId,
      orElse: () => throw StateError('Unknown graph concept: $conceptId'),
    );
  }

  KnowledgeGraphData filtered({KnowledgeNodeStatus? status, String? domain}) {
    final filteredNodes = nodes.where((node) {
      final matchesStatus = status == null || node.status == status;
      final matchesDomain =
          domain == null || node.concept.domains.contains(domain);
      return matchesStatus && matchesDomain;
    }).toList(growable: false);
    final includedIds = filteredNodes.map((node) => node.concept.id).toSet();
    final filteredRelationships = relationships
        .where((relationship) =>
            includedIds.contains(relationship.sourceConceptId) &&
            includedIds.contains(relationship.targetConceptId))
        .toList(growable: false);
    return KnowledgeGraphData._(
      nodes: filteredNodes,
      relationships: filteredRelationships,
      domains: domains,
    );
  }
}

KnowledgeNodeStatus _statusFor(ConceptMastery? mastery, DateTime now) {
  if (mastery == null || mastery.exposureCount == 0) {
    return KnowledgeNodeStatus.unseen;
  }
  final nextReviewAt = mastery.nextReviewAt;
  if (nextReviewAt != null && !nextReviewAt.isAfter(now)) {
    return KnowledgeNodeStatus.due;
  }
  if (mastery.overallScore >= 0.8) return KnowledgeNodeStatus.mastered;
  return KnowledgeNodeStatus.learning;
}
