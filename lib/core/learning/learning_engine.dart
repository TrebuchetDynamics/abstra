import '../database/database_service.dart';
import '../models/concept_mastery.dart';
import '../models/review_response.dart';
import '../scheduling/mastery_scheduler.dart';

class LearningEngine {
  final DatabaseService database;
  final MasteryScheduler scheduler;

  const LearningEngine({
    required this.database,
    this.scheduler = const MasteryScheduler(),
  });

  Future<ConceptMastery> submitReview(ReviewResponse response) async {
    final current = await database.getConceptMastery(response.conceptId);
    final updated = scheduler.applyReview(
      current: current,
      response: response,
    );
    await database.recordReview(response, updated);
    return updated;
  }
}
