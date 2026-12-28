import 'dart:io';

import 'package:ergo/core/content/content_pack_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('bundled Core Reasoning pack is valid and cross-domain', () {
    String read(String path) => File(path).readAsStringSync();
    const root = 'assets/packs/core-reasoning';
    final manifestYaml = read('$root/manifest.yaml');
    final manifest = loadYaml(manifestYaml) as YamlMap;
    final exercisePaths = List<String>.from(manifest['exercises'] as YamlList);
    final pack = const ContentPackParser().parse(
      manifestYaml: manifestYaml,
      conceptsYaml: read('$root/concepts.yaml'),
      overlayYamls: {
        for (final path in manifest['overlays']['es'] as YamlList)
          'i18n/es/$path': read('$root/i18n/es/$path'),
      },
      relationshipsYaml: read('$root/relationships.yaml'),
      exerciseYamls: exercisePaths
          .map((path) => read('$root/$path'))
          .toList(growable: false),
    );

    expect(pack.concepts, hasLength(50));
    expect(pack.exercises, hasLength(352));
    expect(
        pack.exercises.map((exercise) => exercise.id).toSet(), hasLength(352));
    final conceptIds = pack.concepts.map((concept) => concept.id).toSet();
    for (final relationship in pack.relationships) {
      expect(conceptIds, contains(relationship.sourceConceptId));
      expect(conceptIds, contains(relationship.targetConceptId));
    }
    for (final exercise in pack.exercises) {
      expect(exercise.primaryConceptIds, isNotEmpty);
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
      expect(exercise.prompt.trim(), isNotEmpty, reason: exercise.id);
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
        expect(exercise.answers, hasLength(exercise.choices.length),
            reason: exercise.id);
        expect(exercise.answers.toSet(), exercise.choices.toSet(),
            reason: exercise.id);
      }
      if (exercise.showsCausalStructures) {
        expect(
          exercise.choices.every(exercise.choiceDiagrams.containsKey),
          isTrue,
          reason: exercise.id,
        );
      }
      if (exercise.showsGraphCompletion) {
        expect(exercise.graphTemplate, contains('?'), reason: exercise.id);
        expect(exercise.missingGraphKind.trim(), isNotEmpty,
            reason: exercise.id);
      }
    }
    const deepenedConceptIds = {
      'logic',
      'deduction',
      'induction',
      'abduction',
      'necessary_sufficient',
      'conditional_probability',
      'expected_value',
      'distribution',
      'mean_median',
      'variance',
      'ratio',
      'rate',
      'percentage',
      'stock_flow',
      'correlation',
    };
    for (final conceptId in conceptIds) {
      final conceptExercises = pack.exercises
          .where((exercise) => exercise.primaryConceptIds.contains(conceptId))
          .toList(growable: false);
      final domains =
          conceptExercises.expand((exercise) => exercise.domains).toSet();
      final minimumExerciseCount =
          deepenedConceptIds.contains(conceptId) ? 10 : 5;
      expect(
          conceptExercises.length, greaterThanOrEqualTo(minimumExerciseCount),
          reason: conceptId);
      expect(domains.length, greaterThanOrEqualTo(3), reason: conceptId);
    }
  });
}
