import 'dart:collection';

import '../../core/models/concept.dart';
import '../../core/models/concept_mastery.dart';
import '../../core/models/concept_relationship.dart';

enum SkillProgressStatus { mastered, due, learning, available, locked }

class SkillTreeNode {
  final Concept concept;
  final ConceptMastery? mastery;
  final List<String> prerequisiteIds;
  final int level;
  final SkillProgressStatus status;

  const SkillTreeNode({
    required this.concept,
    required this.mastery,
    required this.prerequisiteIds,
    required this.level,
    required this.status,
  });

  bool get isMastered => (mastery?.overallScore ?? 0) >= 0.8;
  bool get isLocked => status == SkillProgressStatus.locked;
}

class SkillTreeLevel {
  final int index;
  final List<SkillTreeNode> nodes;

  const SkillTreeLevel({required this.index, required this.nodes});
}

class SkillTreeData {
  final List<SkillTreeNode> nodes;
  final List<SkillTreeLevel> levels;
  final List<String> domains;
  final SkillTreeNode? recommendedNode;

  const SkillTreeData._({
    required this.nodes,
    required this.levels,
    required this.domains,
    required this.recommendedNode,
  });

  int get masteredCount => nodes.where((node) => node.isMastered).length;

  SkillTreeNode node(String conceptId) => nodes.firstWhere(
        (node) => node.concept.id == conceptId,
        orElse: () => throw StateError('Unknown skill: $conceptId'),
      );

  factory SkillTreeData.build({
    required List<Concept> concepts,
    required List<ConceptRelationship> relationships,
    required List<ConceptMastery> masteries,
    required DateTime now,
  }) {
    final conceptIds = concepts.map((concept) => concept.id).toSet();
    final masteryById = {
      for (final mastery in masteries) mastery.conceptId: mastery,
    };
    final prerequisites = <String, List<String>>{
      for (final concept in concepts) concept.id: <String>[],
    };
    final dependents = <String, List<String>>{};
    for (final relationship in relationships) {
      if (relationship.type != ConceptRelationshipType.requires ||
          !conceptIds.contains(relationship.sourceConceptId) ||
          !conceptIds.contains(relationship.targetConceptId)) {
        continue;
      }
      prerequisites[relationship.sourceConceptId]!.add(
        relationship.targetConceptId,
      );
      dependents
          .putIfAbsent(relationship.targetConceptId, () => [])
          .add(relationship.sourceConceptId);
    }
    for (final values in prerequisites.values) {
      values.sort();
    }

    final levelsById = <String, int>{};
    final remainingPrerequisites = {
      for (final entry in prerequisites.entries) entry.key: entry.value.length,
    };
    final queue = Queue<String>.from(
      concepts
          .where((concept) => remainingPrerequisites[concept.id] == 0)
          .map((concept) => concept.id),
    );
    while (queue.isNotEmpty) {
      final id = queue.removeFirst();
      final level = levelsById[id] ?? 0;
      for (final dependentId in dependents[id] ?? const <String>[]) {
        final candidateLevel = level + 1;
        if (candidateLevel > (levelsById[dependentId] ?? 0)) {
          levelsById[dependentId] = candidateLevel;
        }
        final remaining = remainingPrerequisites[dependentId]! - 1;
        remainingPrerequisites[dependentId] = remaining;
        if (remaining == 0) queue.add(dependentId);
      }
    }

    final nodes = concepts.map((concept) {
      final mastery = masteryById[concept.id];
      final requiredIds = prerequisites[concept.id]!;
      final unlocked = requiredIds.every(
        (id) => (masteryById[id]?.overallScore ?? 0) >= 0.6,
      );
      return SkillTreeNode(
        concept: concept,
        mastery: mastery,
        prerequisiteIds: List.unmodifiable(requiredIds),
        level: levelsById[concept.id] ?? 0,
        status: _statusFor(mastery, unlocked, now),
      );
    }).toList(growable: false)
      ..sort(_compareNodes);

    final byLevel = <int, List<SkillTreeNode>>{};
    for (final node in nodes) {
      byLevel.putIfAbsent(node.level, () => []).add(node);
    }
    final levels = byLevel.entries
        .map(
          (entry) => SkillTreeLevel(
            index: entry.key,
            nodes: List.unmodifiable(entry.value),
          ),
        )
        .toList(growable: false)
      ..sort((a, b) => a.index.compareTo(b.index));
    final candidates = nodes
        .where((node) =>
            node.status == SkillProgressStatus.due ||
            node.status == SkillProgressStatus.learning ||
            node.status == SkillProgressStatus.available)
        .toList(growable: false)
      ..sort(_compareRecommendations);
    final domains =
        concepts.expand((concept) => concept.domains).toSet().toList()..sort();

    return SkillTreeData._(
      nodes: List.unmodifiable(nodes),
      levels: List.unmodifiable(levels),
      domains: List.unmodifiable(domains),
      recommendedNode: candidates.isEmpty ? null : candidates.first,
    );
  }

  SkillTreeData filtered(String? domain) {
    if (domain == null) return this;
    final filteredNodes = nodes
        .where((node) => node.concept.domains.contains(domain))
        .toList(growable: false);
    final byLevel = <int, List<SkillTreeNode>>{};
    for (final node in filteredNodes) {
      byLevel.putIfAbsent(node.level, () => []).add(node);
    }
    final filteredLevels = byLevel.entries
        .map((entry) => SkillTreeLevel(
              index: entry.key,
              nodes: List.unmodifiable(entry.value),
            ))
        .toList(growable: false)
      ..sort((a, b) => a.index.compareTo(b.index));
    final recommendation = filteredNodes
        .where((node) =>
            node.status == SkillProgressStatus.due ||
            node.status == SkillProgressStatus.learning ||
            node.status == SkillProgressStatus.available)
        .toList(growable: false)
      ..sort(_compareRecommendations);
    return SkillTreeData._(
      nodes: filteredNodes,
      levels: filteredLevels,
      domains: domains,
      recommendedNode: recommendation.isEmpty ? null : recommendation.first,
    );
  }
}

SkillProgressStatus _statusFor(
  ConceptMastery? mastery,
  bool unlocked,
  DateTime now,
) {
  final reviewed = mastery != null && mastery.exposureCount > 0;
  if (reviewed &&
      mastery.nextReviewAt != null &&
      !mastery.nextReviewAt!.isAfter(now)) {
    return SkillProgressStatus.due;
  }
  if ((mastery?.overallScore ?? 0) >= 0.8) {
    return SkillProgressStatus.mastered;
  }
  if (reviewed) return SkillProgressStatus.learning;
  return unlocked ? SkillProgressStatus.available : SkillProgressStatus.locked;
}

int _compareNodes(SkillTreeNode a, SkillTreeNode b) {
  final byLevel = a.level.compareTo(b.level);
  if (byLevel != 0) return byLevel;
  final byDifficulty = a.concept.difficulty.compareTo(b.concept.difficulty);
  return byDifficulty != 0
      ? byDifficulty
      : a.concept.name.compareTo(b.concept.name);
}

int _compareRecommendations(SkillTreeNode a, SkillTreeNode b) {
  int priority(SkillProgressStatus status) => switch (status) {
        SkillProgressStatus.due => 0,
        SkillProgressStatus.learning => 1,
        SkillProgressStatus.available => 2,
        SkillProgressStatus.mastered => 3,
        SkillProgressStatus.locked => 4,
      };
  final byPriority = priority(a.status).compareTo(priority(b.status));
  return byPriority != 0 ? byPriority : _compareNodes(a, b);
}
