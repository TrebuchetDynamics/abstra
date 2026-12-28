import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/learning/learning_engine.dart';
import '../../core/models/exercise.dart';
import '../../core/models/review_response.dart';

typedef ChoiceShuffler = void Function(List<String> choices);

List<String> _initialOrder(Exercise exercise) => exercise.requiresOrdering
    ? List<String>.unmodifiable(exercise.choices)
    : const [];

List<String> _presentedChoices(
  Exercise exercise,
  ChoiceShuffler? shuffleChoices,
) {
  if (exercise.requiresOrdering || exercise.requiresSelfAssessment) {
    return const [];
  }
  final choices = exercise.choices.toList(growable: true);
  if (shuffleChoices == null) {
    choices.shuffle();
  } else {
    shuffleChoices(choices);
  }
  return List<String>.unmodifiable(choices);
}

bool _sameOrder(List<String> selected, List<String> answers) {
  if (selected.length != answers.length) return false;
  for (var index = 0; index < selected.length; index++) {
    if (selected[index] != answers[index]) return false;
  }
  return true;
}

bool _sameSet(List<String> selected, List<String> answers) {
  final selectedSet = selected.toSet();
  final answerSet = answers.toSet();
  return selectedSet.length == answerSet.length &&
      selectedSet.every(answerSet.contains);
}

class PracticeSessionState {
  final List<Exercise> exercises;
  final int currentIndex;
  final List<String> selectedChoices;
  final List<String> presentedChoices;
  final List<String> orderedChoices;
  final String freeResponse;
  final double? confidence;
  final bool answerRevealed;
  final bool? wasCorrect;
  final bool submitting;
  final int correctCount;
  final bool completed;
  final DateTime startedAt;
  final DateTime? submittedAt;

  const PracticeSessionState({
    required this.exercises,
    required this.currentIndex,
    required this.selectedChoices,
    required this.presentedChoices,
    required this.orderedChoices,
    required this.freeResponse,
    required this.confidence,
    required this.answerRevealed,
    required this.wasCorrect,
    required this.submitting,
    required this.correctCount,
    required this.completed,
    required this.startedAt,
    required this.submittedAt,
  });

  Exercise get currentExercise => exercises[currentIndex];
  String? get selectedChoice =>
      selectedChoices.length == 1 ? selectedChoices.first : null;
  bool isChoiceSelected(String choice) => selectedChoices.contains(choice);

  bool get canSubmit {
    final hasResponse = currentExercise.requiresSelfAssessment
        ? freeResponse.trim().isNotEmpty
        : currentExercise.requiresOrdering
            ? orderedChoices.length == currentExercise.choices.length
            : selectedChoices.isNotEmpty;
    return !completed &&
        !answerRevealed &&
        !submitting &&
        hasResponse &&
        confidence != null;
  }

  bool get canSelfAssess =>
      !completed &&
      answerRevealed &&
      currentExercise.requiresSelfAssessment &&
      wasCorrect == null &&
      !submitting;

  int get completedCount => completed ? exercises.length : currentIndex;

  PracticeSessionState copyWith({
    List<String>? selectedChoices,
    List<String>? presentedChoices,
    List<String>? orderedChoices,
    String? freeResponse,
    double? confidence,
    bool? answerRevealed,
    bool? wasCorrect,
    bool? submitting,
    int? correctCount,
    DateTime? submittedAt,
  }) {
    return PracticeSessionState(
      exercises: exercises,
      currentIndex: currentIndex,
      selectedChoices: selectedChoices ?? this.selectedChoices,
      presentedChoices: presentedChoices ?? this.presentedChoices,
      orderedChoices: orderedChoices ?? this.orderedChoices,
      freeResponse: freeResponse ?? this.freeResponse,
      confidence: confidence ?? this.confidence,
      answerRevealed: answerRevealed ?? this.answerRevealed,
      wasCorrect: wasCorrect ?? this.wasCorrect,
      submitting: submitting ?? this.submitting,
      correctCount: correctCount ?? this.correctCount,
      completed: completed,
      startedAt: startedAt,
      submittedAt: submittedAt ?? this.submittedAt,
    );
  }
}

class PracticeSessionController extends StateNotifier<PracticeSessionState> {
  final LearningEngine learningEngine;
  final DateTime Function() _now;
  final ChoiceShuffler? _shuffleChoices;
  final void Function(String conceptId)? onReviewSaved;

  PracticeSessionController({
    required List<Exercise> exercises,
    required this.learningEngine,
    DateTime Function()? now,
    ChoiceShuffler? shuffleChoices,
    this.onReviewSaved,
  })  : assert(exercises.isNotEmpty),
        _now = now ?? DateTime.now,
        _shuffleChoices = shuffleChoices,
        super(
          PracticeSessionState(
            exercises: List<Exercise>.unmodifiable(exercises),
            currentIndex: 0,
            selectedChoices: const [],
            presentedChoices:
                _presentedChoices(exercises.first, shuffleChoices),
            orderedChoices: _initialOrder(exercises.first),
            freeResponse: '',
            confidence: null,
            answerRevealed: false,
            wasCorrect: null,
            submitting: false,
            correctCount: 0,
            completed: false,
            startedAt: (now ?? DateTime.now)(),
            submittedAt: null,
          ),
        );

  void selectChoice(String choice) {
    if (!_canChangeResponse() || state.currentExercise.requiresOrdering) return;
    _validateChoice(choice);
    state = state.copyWith(selectedChoices: List.unmodifiable([choice]));
  }

  void toggleChoice(String choice) {
    if (!_canChangeResponse()) return;
    _validateChoice(choice);
    if (!state.currentExercise.allowsMultipleSelections) {
      selectChoice(choice);
      return;
    }
    final updated = state.selectedChoices.toList(growable: true);
    if (updated.remove(choice)) {
      state = state.copyWith(selectedChoices: List.unmodifiable(updated));
      return;
    }
    if (updated.length >= state.currentExercise.maximumSelections) return;
    updated.add(choice);
    state = state.copyWith(selectedChoices: List.unmodifiable(updated));
  }

  void moveOrderedChoice(String choice, int offset) {
    if (!_canChangeResponse() || !state.currentExercise.requiresOrdering) {
      return;
    }
    final currentIndex = state.orderedChoices.indexOf(choice);
    if (currentIndex < 0) {
      throw ArgumentError.value(choice, 'choice', 'is not an ordering item');
    }
    final targetIndex = currentIndex + offset;
    if (targetIndex < 0 || targetIndex >= state.orderedChoices.length) {
      return;
    }
    final updated = state.orderedChoices.toList(growable: true);
    final item = updated.removeAt(currentIndex);
    updated.insert(targetIndex, item);
    state = state.copyWith(orderedChoices: List.unmodifiable(updated));
  }

  bool _canChangeResponse() =>
      !state.answerRevealed && !state.completed && !state.submitting;

  void _validateChoice(String choice) {
    if (!state.currentExercise.choices.contains(choice)) {
      throw ArgumentError.value(choice, 'choice', 'is not an available choice');
    }
  }

  void updateFreeResponse(String response) {
    if (!_canChangeResponse()) return;
    if (!state.currentExercise.requiresSelfAssessment) return;
    state = state.copyWith(freeResponse: response);
  }

  void setConfidence(double confidence) {
    if (!_canChangeResponse()) return;
    if (confidence < 0 || confidence > 1) {
      throw ArgumentError.value(confidence, 'confidence', 'must be 0 to 1');
    }
    state = state.copyWith(confidence: confidence);
  }

  Future<void> submit() async {
    if (!state.canSubmit) {
      throw StateError('Provide a response and confidence before submitting');
    }
    final snapshot = state;
    final exercise = snapshot.currentExercise;
    final reviewedAt = _now();
    if (exercise.requiresSelfAssessment) {
      state = snapshot.copyWith(
        answerRevealed: true,
        submittedAt: reviewedAt,
      );
      return;
    }

    final correct = exercise.requiresOrdering
        ? _sameOrder(snapshot.orderedChoices, exercise.answers)
        : _sameSet(snapshot.selectedChoices, exercise.answers);
    state = snapshot.copyWith(submitting: true);
    try {
      await _saveReview(
        snapshot: snapshot,
        correct: correct,
        reviewedAt: reviewedAt,
      );
      state = snapshot.copyWith(
        answerRevealed: true,
        wasCorrect: correct,
        submitting: false,
        correctCount: snapshot.correctCount + (correct ? 1 : 0),
        submittedAt: reviewedAt,
      );
    } catch (_) {
      state = snapshot.copyWith(submitting: false);
      rethrow;
    }
  }

  Future<void> selfAssess({required bool correct}) async {
    if (!state.canSelfAssess) {
      throw StateError('Reveal the reflection guide before self-assessing');
    }
    final snapshot = state;
    final reviewedAt = snapshot.submittedAt!;
    state = snapshot.copyWith(submitting: true);
    try {
      await _saveReview(
        snapshot: snapshot,
        correct: correct,
        reviewedAt: reviewedAt,
      );
      state = snapshot.copyWith(
        wasCorrect: correct,
        submitting: false,
        correctCount: snapshot.correctCount + (correct ? 1 : 0),
      );
    } catch (_) {
      state = snapshot.copyWith(submitting: false);
      rethrow;
    }
  }

  Future<void> _saveReview({
    required PracticeSessionState snapshot,
    required bool correct,
    required DateTime reviewedAt,
  }) async {
    final exercise = snapshot.currentExercise;
    final latency = reviewedAt.difference(snapshot.startedAt);
    for (final conceptId in exercise.primaryConceptIds.toSet()) {
      await learningEngine.submitReview(
        ReviewResponse(
          exerciseId: exercise.id,
          conceptId: conceptId,
          exerciseType: exercise.type,
          domain: exercise.domains.isEmpty ? 'general' : exercise.domains.first,
          exerciseDifficulty: exercise.difficulty,
          correct: correct,
          responseLatency: latency.isNegative ? Duration.zero : latency,
          confidence: snapshot.confidence,
          reviewedAt: reviewedAt,
        ),
      );
      onReviewSaved?.call(conceptId);
    }
  }

  void next() {
    if (!state.answerRevealed ||
        state.wasCorrect == null ||
        state.submitting ||
        state.completed) {
      return;
    }
    if (state.currentIndex == state.exercises.length - 1) {
      state = PracticeSessionState(
        exercises: state.exercises,
        currentIndex: state.currentIndex,
        selectedChoices: state.selectedChoices,
        presentedChoices: state.presentedChoices,
        orderedChoices: state.orderedChoices,
        freeResponse: state.freeResponse,
        confidence: state.confidence,
        answerRevealed: state.answerRevealed,
        wasCorrect: state.wasCorrect,
        submitting: false,
        correctCount: state.correctCount,
        completed: true,
        startedAt: state.startedAt,
        submittedAt: state.submittedAt,
      );
      return;
    }

    state = PracticeSessionState(
      exercises: state.exercises,
      currentIndex: state.currentIndex + 1,
      selectedChoices: const [],
      presentedChoices: _presentedChoices(
        state.exercises[state.currentIndex + 1],
        _shuffleChoices,
      ),
      orderedChoices: _initialOrder(state.exercises[state.currentIndex + 1]),
      freeResponse: '',
      confidence: null,
      answerRevealed: false,
      wasCorrect: null,
      submitting: false,
      correctCount: state.correctCount,
      completed: false,
      startedAt: _now(),
      submittedAt: null,
    );
  }
}
