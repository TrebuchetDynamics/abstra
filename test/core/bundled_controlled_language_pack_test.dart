import 'dart:io';

import 'package:ergo/core/content/content_pack_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('bundled Controlled Language pack is valid and cross-domain', () {
    String read(String path) => File(path).readAsStringSync();
    const root = 'assets/packs/controlled-language';
    final manifestYaml = read('$root/manifest.yaml');
    final manifest = loadYaml(manifestYaml) as YamlMap;
    final exercisePaths = List<String>.from(manifest['exercises'] as YamlList);
    final pack = const ContentPackParser().parse(
      manifestYaml: manifestYaml,
      conceptsYaml: read('$root/concepts.yaml'),
      relationshipsYaml: read('$root/relationships.yaml'),
      exerciseYamls: exercisePaths
          .map((path) => read('$root/$path'))
          .toList(growable: false),
    );

    expect(pack.manifest.id, 'controlled_language');
    expect(pack.concepts, hasLength(10));
    expect(pack.exercises, hasLength(60));
    expect(
        pack.exercises.map((exercise) => exercise.id).toSet(), hasLength(60));

    final conceptIds = pack.concepts.map((concept) => concept.id).toSet();
    final coreConcepts = loadYaml(
      read('assets/packs/core-reasoning/concepts.yaml'),
    ) as YamlMap;
    final coreConceptIds = (coreConcepts['concepts'] as YamlList)
        .map((concept) => (concept as YamlMap)['id'] as String)
        .toSet();
    expect(conceptIds.intersection(coreConceptIds), isEmpty);

    for (final concept in pack.concepts) {
      expect(concept.domains, contains('controlled_language'),
          reason: concept.id);
    }
    for (final relationship in pack.relationships) {
      expect(conceptIds, contains(relationship.sourceConceptId));
      expect(conceptIds, contains(relationship.targetConceptId));
    }
    for (final exercise in pack.exercises) {
      expect(
        exercise.primaryConceptIds.every(conceptIds.contains),
        isTrue,
        reason: exercise.id,
      );
      expect(
        exercise.secondaryConceptIds.every(conceptIds.contains),
        isTrue,
        reason: exercise.id,
      );
      expect(exercise.explanation.trim(), isNotEmpty, reason: exercise.id);
      if (!exercise.requiresSelfAssessment) {
        expect(exercise.choices, isNotEmpty, reason: exercise.id);
        expect(exercise.answers, isNotEmpty, reason: exercise.id);
        expect(
          exercise.answers.every(exercise.choices.contains),
          isTrue,
          reason: exercise.id,
        );
      }
      if (exercise.type.storageValue == 'ordering') {
        expect(exercise.answers.toSet(), exercise.choices.toSet(),
            reason: exercise.id);
      }
    }
    for (final conceptId in conceptIds) {
      final conceptExercises = pack.exercises
          .where((exercise) => exercise.primaryConceptIds.contains(conceptId))
          .toList(growable: false);
      final domains =
          conceptExercises.expand((exercise) => exercise.domains).toSet();
      expect(conceptExercises.length, greaterThanOrEqualTo(5),
          reason: conceptId);
      expect(domains.length, greaterThanOrEqualTo(3), reason: conceptId);
    }
  });
}
