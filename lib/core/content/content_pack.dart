import '../models/concept.dart';
import '../models/concept_relationship.dart';
import '../models/exercise.dart';

class ContentPackManifest {
  final String id;
  final String name;
  final String version;
  final int schemaVersion;
  final String locale;
  final String conceptsFile;
  final String relationshipsFile;
  final List<String> exerciseFiles;

  const ContentPackManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.schemaVersion,
    this.locale = 'en',
    this.conceptsFile = 'concepts.yaml',
    this.relationshipsFile = 'relationships.yaml',
    this.exerciseFiles = const [],
  });
}

class ContentPack {
  final ContentPackManifest manifest;
  final List<Concept> concepts;
  final List<ConceptRelationship> relationships;
  final List<Exercise> exercises;

  const ContentPack({
    required this.manifest,
    required this.concepts,
    required this.relationships,
    required this.exercises,
  });
}
