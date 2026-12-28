import 'package:yaml/yaml.dart';

import '../models/concept.dart';
import '../models/concept_relationship.dart';
import '../models/exercise.dart';
import 'content_overlay.dart';
import 'content_pack.dart';

class ContentPackParser {
  static const supportedSchemaVersion = 1;

  const ContentPackParser();

  ContentPackManifest parseManifest(String manifestYaml) {
    final map = _document(manifestYaml, 'manifest');
    final overlays = _map(map['overlays'] ?? const {}, 'manifest.overlays');
    final manifest = ContentPackManifest(
      id: _requiredString(map, 'id', 'manifest'),
      name: _requiredString(map, 'name', 'manifest'),
      version: _requiredString(map, 'version', 'manifest'),
      schemaVersion: _requiredInt(map, 'schema_version', 'manifest'),
      locale: _optionalString(map, 'locale') ?? 'en',
      conceptsFile: _optionalString(map, 'concepts') ?? 'concepts.yaml',
      relationshipsFile:
          _optionalString(map, 'relationships') ?? 'relationships.yaml',
      overlayFiles: {
        for (final entry in overlays.entries)
          entry.key: _stringList(entry.value, 'manifest.overlays.${entry.key}'),
      },
      exerciseFiles: _stringList(
        map['exercises'],
        'manifest.exercises',
        optional: true,
      ),
    );
    if (manifest.schemaVersion != supportedSchemaVersion) {
      throw FormatException(
        'Unsupported content-pack schema ${manifest.schemaVersion}; '
        'expected $supportedSchemaVersion',
      );
    }
    final sources = {manifest.conceptsFile, ...manifest.exerciseFiles};
    for (final entry in manifest.overlayFiles.entries) {
      if (entry.key == manifest.locale ||
          !RegExp(r'^[a-z]{2}$').hasMatch(entry.key) ||
          entry.value.toSet().length != entry.value.length ||
          !entry.value.every(sources.contains)) {
        throw FormatException(
            'Invalid overlay locale or source path: ${entry.key}');
      }
    }
    return manifest;
  }

  ContentPack parse({
    required String manifestYaml,
    required String conceptsYaml,
    required String relationshipsYaml,
    required List<String> exerciseYamls,
    Map<String, String> overlayYamls = const {},
    bool preview = false,
  }) {
    final manifest = parseManifest(manifestYaml);

    final conceptRows = _requiredList(
      _document(conceptsYaml, 'concepts'),
      'concepts',
      'concepts',
    );
    final concepts = conceptRows.map((value) {
      final row = _map(value, 'concept');
      return Concept(
        id: _requiredString(row, 'id', 'concept'),
        name: _requiredString(row, 'name', 'concept'),
        domains: _stringList(row['domains'], 'concept.domains'),
        difficulty: _requiredInt(row, 'difficulty', 'concept'),
        summary: _requiredString(row, 'summary', 'concept'),
        intuition: _optionalString(row, 'intuition') ?? '',
        canonicalExample: _optionalString(row, 'canonical_example') ?? '',
        whyItHappens: _optionalString(row, 'why_it_happens') ?? '',
        commonMistake: _optionalString(row, 'common_mistake') ?? '',
        applications: _stringList(
          row['applications'],
          'concept.applications',
          optional: true,
        ),
        tags: _stringList(row['tags'], 'concept.tags', optional: true),
        packId: manifest.id,
      );
    }).toList(growable: false);

    final relationshipRows = _requiredList(
      _document(relationshipsYaml, 'relationships'),
      'relationships',
      'relationships',
    );
    final relationships = relationshipRows.map((value) {
      final row = _map(value, 'relationship');
      return ConceptRelationship(
        sourceConceptId: _requiredString(row, 'source', 'relationship'),
        targetConceptId: _requiredString(row, 'target', 'relationship'),
        type: ConceptRelationshipType.fromStorage(
          _requiredString(row, 'type', 'relationship'),
        ),
        packId: manifest.id,
      );
    }).toList(growable: false);

    final exercises = <Exercise>[];
    final exerciseFiles = <String, String>{};
    for (final (index, document) in exerciseYamls.indexed) {
      final rows = _requiredList(
        _document(document, 'exercises'),
        'exercises',
        'exercises',
      );
      for (final value in rows) {
        final row = _map(value, 'exercise');
        final conceptMap = _map(row['concepts'], 'exercise.concepts');
        final id = _requiredString(row, 'id', 'exercise');
        if (index < manifest.exerciseFiles.length) {
          exerciseFiles[id] = manifest.exerciseFiles[index];
        }
        exercises.add(Exercise(
          id: id,
          type: ExerciseType.fromStorage(
            _requiredString(row, 'type', 'exercise'),
          ),
          primaryConceptIds: _stringList(
            conceptMap['primary'],
            'exercise.concepts.primary',
          ),
          secondaryConceptIds: _stringList(
            conceptMap['secondary'],
            'exercise.concepts.secondary',
            optional: true,
          ),
          difficulty: _requiredInt(row, 'difficulty', 'exercise'),
          domains: _stringList(row['domains'], 'exercise.domains'),
          prompt: _requiredString(row, 'prompt', 'exercise'),
          choices: _stringList(
            row['choices'],
            'exercise.choices',
            optional: true,
          ),
          answers: _stringList(
            row['answer'],
            'exercise.answer',
            optional: true,
          ),
          explanation: _optionalString(row, 'explanation') ?? '',
          transferDomains: _stringList(
            row['transfer_domains'],
            'exercise.transfer_domains',
            optional: true,
          ),
          payload: row['payload'] == null
              ? const {}
              : _map(row['payload'], 'exercise.payload'),
          packId: manifest.id,
        ));
      }
    }

    final conceptsById = {for (final c in concepts) c.id: c};
    final exercisesById = {for (final e in exercises) e.id: e};
    if (concepts.length != conceptsById.length ||
        exercises.length != exercisesById.length) {
      throw const FormatException('Duplicate concept or exercise ID');
    }

    final conceptOverlays = <ContentOverlay>[];
    final exerciseOverlays = <ContentOverlay>[];
    for (final entry in manifest.overlayFiles.entries) {
      for (final file in entry.value) {
        final path = 'i18n/${entry.key}/$file';
        final yaml = overlayYamls[path];
        if (yaml == null) {
          if (preview) continue;
          throw FormatException('Missing overlay: $path');
        }
        final isConcept = file == manifest.conceptsFile;
        final key = isConcept ? 'concepts' : 'exercises';
        final rows = _requiredList(_document(yaml, path), key, path);
        final seen = <String>{};
        for (final row in rows) {
          final overlay = ContentOverlay.parse(entry.key, _map(row, path));
          final id = overlay.id;
          final concept = conceptsById[id];
          final exercise = exercisesById[id];
          if (!seen.add(id) ||
              (isConcept
                  ? concept == null
                  : exercise == null || exerciseFiles[id] != file)) {
            throw FormatException('Duplicate or unknown ID in $path: $id');
          }
          final hash =
              sourceHash(isConcept ? concept!.toMap() : exercise!.toMap());
          if (overlay.sourceHash != hash) {
            if (preview) continue;
            throw FormatException('Outdated overlay in $path: $id');
          }
          if (isConcept) {
            overlay.validateConcept(concept!);
            conceptOverlays.add(overlay);
          } else {
            overlay.validateExercise(exercise!);
            exerciseOverlays.add(overlay);
          }
        }
      }
    }

    return ContentPack(
      conceptOverlays: List.unmodifiable(conceptOverlays),
      exerciseOverlays: List.unmodifiable(exerciseOverlays),
      manifest: manifest,
      concepts: concepts,
      relationships: relationships,
      exercises: List.unmodifiable(exercises),
    );
  }

  Map<String, dynamic> _document(String yaml, String context) {
    final value = _plain(loadYaml(yaml));
    return _map(value, context);
  }

  dynamic _plain(dynamic value) {
    if (value is YamlMap) {
      return <String, dynamic>{
        for (final entry in value.entries)
          entry.key.toString(): _plain(entry.value),
      };
    }
    if (value is YamlList) {
      return value.map(_plain).toList(growable: false);
    }
    return value;
  }

  Map<String, dynamic> _map(dynamic value, String context) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    throw FormatException('$context must be a map');
  }

  List<dynamic> _requiredList(
    Map<String, dynamic> map,
    String key,
    String context,
  ) {
    final value = map[key];
    if (value is List) return value;
    throw FormatException('$context.$key must be a list');
  }

  List<String> _stringList(
    dynamic value,
    String context, {
    bool optional = false,
  }) {
    if (value == null && optional) return const [];
    if (value is String) return [value];
    if (value is List && value.every((item) => item is String)) {
      return List<String>.unmodifiable(value.cast<String>());
    }
    throw FormatException('$context must be a string or list of strings');
  }

  String _requiredString(
    Map<String, dynamic> map,
    String key,
    String context,
  ) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('$context.$key must be a non-empty string');
  }

  String? _optionalString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('$key must be a string');
  }

  int _requiredInt(
    Map<String, dynamic> map,
    String key,
    String context,
  ) {
    final value = map[key];
    if (value is int) return value;
    throw FormatException('$context.$key must be an integer');
  }
}
