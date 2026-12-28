import 'dart:io';

import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/content_overlay.dart';
import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/content/content_pack_parser.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _root = 'assets/packs/core-reasoning';

// The explicit pilot is independent of the manifest. Dropping a file or a
// single row must fail even when the remaining bundle would parse normally.
const _concepts = {'abstraction', 'probability', 'opportunity_cost'};
const _exercises = {
  'abstraction_software_001',
  'opportunity_business_001',
  'opportunity_policy_001',
  'abstraction_generation_001',
  'synthesis_product_workflow_001',
  'opportunity_cost_explanation_001',
  'probability_counterexample_001',
  'opportunity_cost_ordering_001',
  'causation_shared_driver_001',
  'abstraction_graph_001',
  'probability_application_001',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Spanish pilot covers each required ID and all exercise types',
      () async {
    final pack = await BundledContentPackLoader(bundle: rootBundle).load(_root);
    expect(pack.conceptOverlays.map((o) => o.id), unorderedEquals(_concepts));
    expect(pack.exerciseOverlays.map((o) => o.id), unorderedEquals(_exercises));
    final types = <ExerciseType>{};
    final names = <String, String>{};
    for (final overlay in [...pack.conceptOverlays, ...pack.exerciseOverlays]) {
      expect(overlay.locale, 'es');
      expect(overlay.review, isIn(['pending', 'reviewed']));
    }
    for (final overlay in pack.conceptOverlays) {
      final source = pack.concepts.singleWhere((c) => c.id == overlay.id);
      expect(overlay.sourceHash, sourceHash(source.toMap()), reason: source.id);
      final translated = overlay.translateConcept(source);
      expect(translated.toMap(), source.toMap());
      expect(translated.name, isNot(source.name));
      names[source.id] = translated.name;
    }
    for (final overlay in pack.exerciseOverlays) {
      final source = pack.exercises.singleWhere((e) => e.id == overlay.id);
      types.add(source.type);
      expect(overlay.sourceHash, sourceHash(source.toMap()), reason: source.id);
      final translated = overlay.translateExercise(source);
      expect(translated.source, same(source));
      expect(translated.toMap(), source.toMap());
      expect(translated.prompt, isNot(source.prompt));
      expect(translated.explanation, isNot(source.explanation));
      expect(translated.choices, same(source.choices));
      expect(translated.answers, same(source.answers));
      expect(translated.choiceLabels.keys, source.choices);
      expect(translated.choiceLabels.values.toSet(),
          hasLength(source.choices.length));
      for (final choice in source.choices.where(names.containsKey)) {
        expect(translated.choiceLabels[choice], names[choice],
            reason: source.id);
      }
      if (source.showsGraphCompletion) {
        expect(translated.graphTemplate, contains('Detalles'));
        expect(translated.missingGraphKind, source.missingGraphKind);
      }
      if (source.showsCausalStructures) {
        expect(translated.choiceDiagrams, source.choiceDiagrams);
        expect(translated.choiceDiagrams[source.answers.single], 'X ← Z → Y');
      }
      if (source.allowsMultipleSelections) {
        expect(translated.maximumSelections, source.maximumSelections);
      }
    }
    expect(types, ExerciseType.values.toSet());
  });

  test('the fingerprint covers source and grading, independent of map order',
      () {
    final item = {'answers': '["a"]', 'payload': '{"x":1,"y":2}'};
    expect(sourceHash(item),
        sourceHash({'payload': '{"y":2,"x":1}', 'answers': '["a"]'}));
    expect(sourceHash({...item, 'answers': '["b"]'}), isNot(sourceHash(item)));
    expect(sourceHash({...item, 'payload': '{"x":2,"y":1}'}),
        isNot(sourceHash(item)));
  });

  const mirror = 'i18n/es/exercises/recognition.yaml';
  String read(String path) => File('$_root/$path').readAsStringSync();
  final valid = read(mirror);

  ContentPack parse(String? yaml, {bool edit = false, bool preview = false}) {
    final source = read('exercises/recognition.yaml');
    return const ContentPackParser().parse(
      manifestYaml: '''
id: core_reasoning
name: Core Reasoning
version: 0.20.1
schema_version: 1
exercises: [exercises/recognition.yaml]
overlays:
  es: [exercises/recognition.yaml]
''',
      conceptsYaml: 'concepts: []',
      relationshipsYaml: 'relationships: []',
      exerciseYamls: [
        edit ? source.replaceFirst('An API', 'A new API') : source
      ],
      overlayYamls: {if (yaml != null) mirror: yaml},
      preview: preview,
    );
  }

  test('missing or stale overlays fail strict parsing and fall back in preview',
      () {
    expect(parse(valid).exerciseOverlays, hasLength(1));
    expect(() => parse(null), throwsFormatException);
    expect(() => parse(valid, edit: true), throwsFormatException);
    expect(parse(null, preview: true).exerciseOverlays, isEmpty);
    final preview = parse(valid, preview: true, edit: true);
    expect(preview.exerciseOverlays, isEmpty);
    expect(preview.exercises.first.prompt, contains('A new API'));
  });

  test('invalid IDs, grading fields and ambiguous choice labels are rejected',
      () {
    for (final yaml in [
      valid.replaceFirst('abstraction_software_001', 'wrong_file'),
      valid.replaceFirst(
          RegExp('review: (pending|reviewed)'), 'review: unknown'),
      '$valid    answer: [probability]\n',
      '$valid    difficulty: 4\n',
      '$valid    type: application\n',
      valid.replaceFirst(', Probabilidad,', ','),
      valid.replaceFirst('Probabilidad,', 'abstracción,'),
      valid + valid.substring(valid.indexOf('  - id:')),
    ]) {
      expect(() => parse(yaml), throwsFormatException);
    }
  });
}
