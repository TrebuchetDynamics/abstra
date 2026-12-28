import '../models/concept.dart';
import '../models/concept_relationship.dart';
import '../models/exercise.dart';
import 'content_overlay.dart';

class ContentPackManifest {
  final String id;
  final String name;
  final String version;
  final int schemaVersion;
  final String locale;
  final String conceptsFile;
  final String relationshipsFile;
  final List<String> exerciseFiles;
  final Map<String, List<String>> overlayFiles;

  const ContentPackManifest({
    required this.id,
    required this.name,
    required this.version,
    required this.schemaVersion,
    this.locale = 'en',
    this.conceptsFile = 'concepts.yaml',
    this.relationshipsFile = 'relationships.yaml',
    this.exerciseFiles = const [],
    this.overlayFiles = const {},
  });
}

class ContentPack {
  final ContentPackManifest manifest;
  final List<Concept> concepts;
  final List<ConceptRelationship> relationships;
  final List<Exercise> exercises;
  final List<ContentOverlay> conceptOverlays;
  final List<ContentOverlay> exerciseOverlays;

  const ContentPack({
    required this.manifest,
    required this.concepts,
    required this.relationships,
    required this.exercises,
    this.conceptOverlays = const [],
    this.exerciseOverlays = const [],
  });
}
