import '../database/database_service.dart';
import '../models/exercise.dart';
import 'overlay_lookup.dart';

class ExerciseRepository {
  final DatabaseService database;
  final String locale;

  const ExerciseRepository(this.database, {this.locale = 'en'});

  Future<List<Exercise>> getAll() async =>
      _localized(await database.getExercises());

  Future<Exercise?> getById(String id) async {
    final source = await database.getExercise(id);
    return source == null ? null : display(source);
  }

  Future<List<Exercise>> getForConcept(String conceptId) async =>
      _localized(await database.getExercisesForConcept(conceptId));

  /// Display the pinned source without re-reading a potentially changed
  /// exercise from the pack or exposing translated values to the grader.
  Future<Exercise> display(Exercise source) async =>
      (await _localized([source.source])).single;

  Future<List<Exercise>> _localized(List<Exercise> items) async {
    if (locale == 'en' || items.isEmpty) return items;
    final overlays = await database.getExerciseOverlays(locale,
        id: items.length == 1 ? items.single.id : null);
    return items.map((item) {
      final overlay = overlayFor(
          id: item.id, locale: locale, overlays: overlays, source: item.toMap);
      return overlay?.translateExercise(item) ?? item;
    }).toList(growable: false);
  }
}
