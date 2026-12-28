import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/models/exercise.dart';

/// A small edition made solely of actual bundled records. Keep their source
/// fields, grading and hashes intact so widget tests exercise the real loader.
ContentPack overlaySample(ContentPack core, Set<ExerciseType> types,
    {String version = '1.0.0'}) {
  final overlayIds = core.exerciseOverlays.map((o) => o.id).toSet();
  final exercises = core.exercises
      .where((e) => overlayIds.contains(e.id) && types.contains(e.type))
      .toList();
  final ids = exercises.map((e) => e.id).toSet();
  final concepts = {
    for (final o in core.conceptOverlays) o.id,
    for (final e in exercises) ...e.primaryConceptIds,
    for (final e in exercises) ...e.secondaryConceptIds,
  };
  return ContentPack(
    manifest: ContentPackManifest(
        id: core.manifest.id,
        name: core.manifest.name,
        version: version,
        schemaVersion: core.manifest.schemaVersion),
    concepts: core.concepts.where((c) => concepts.contains(c.id)).toList(),
    exercises: exercises,
    relationships: const [],
    conceptOverlays: core.conceptOverlays,
    exerciseOverlays:
        core.exerciseOverlays.where((o) => ids.contains(o.id)).toList(),
  );
}
