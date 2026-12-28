import '../database/database_service.dart';
import '../models/review_response.dart';

class ReviewRepository {
  final DatabaseService database;

  const ReviewRepository(this.database);

  Future<List<ReviewResponse>> getAll() => database.getReviewHistoryAll();

  Future<List<ReviewResponse>> getActive() => database.getActiveReviewHistory();

  Future<List<ReviewResponse>> getForConcept(String conceptId) =>
      database.getReviewHistory(conceptId);
}
