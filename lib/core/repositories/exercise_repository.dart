import '../database/database_service.dart';
import '../models/exercise.dart';

class ExerciseRepository {
  final DatabaseService database;

  const ExerciseRepository(this.database);

  Future<List<Exercise>> getAll() => database.getExercises();

  Future<Exercise?> getById(String id) => database.getExercise(id);

  Future<List<Exercise>> getForConcept(String conceptId) =>
      database.getExercisesForConcept(conceptId);
}
