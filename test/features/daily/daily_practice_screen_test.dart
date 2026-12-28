import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/features/daily/daily_practice_screen.dart';
import 'package:ergo/features/daily/daily_session_planner.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/practice/practice_providers.dart';
import 'package:ergo/features/practice/practice_session_controller.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('runs the planned activities as one mixed daily session',
      (tester) async {
    const concept = Concept(
      id: 'a',
      name: 'Opportunity Cost',
      domains: ['economics'],
      difficulty: 1,
      summary: 'Foregone alternatives matter.',
    );
    final first = _exercise('first', ExerciseType.recognition, 'business');
    final second = _exercise('second', ExerciseType.transfer, 'medicine');
    final plan = DailySessionPlan([
      DailySessionItem(
        kind: DailyActivityKind.newConcept,
        concept: concept,
        exercise: first,
      ),
      DailySessionItem(
        kind: DailyActivityKind.transfer,
        concept: concept,
        exercise: second,
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider.overrideWithValue(const AsyncData({})),
          dailySessionPlanProvider.overrideWith((ref) async => plan),
          dailyPracticeSessionControllerProvider.overrideWith(
            (ref) => PracticeSessionController(
              exercises: [first, second],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DailyPracticeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 2'), findsOneWidget);
    expect(find.text('Recognition'), findsOneWidget);
    expect(find.text('Business'), findsOneWidget);
    await _answerCorrectly(tester);
    expect(find.text('Next question'), findsOneWidget);
    await tester.tap(find.text('Next question'));
    await tester.pump();

    expect(find.text('Question 2 of 2'), findsOneWidget);
    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Medicine'), findsOneWidget);
    await _answerCorrectly(tester);
    expect(find.text('Finish session'), findsOneWidget);
    await tester.tap(find.text('Finish session'));
    await tester.pump();

    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('2 of 2 correct'), findsOneWidget);
    expect(find.text('Back to library'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _answerCorrectly(WidgetTester tester) async {
  await tester.tap(find.text('Yes'));
  await tester.pump();
  await tester.tap(find.text('75%'));
  await tester.pump();
  await tester.tap(find.text('Check answer'));
  await tester.pump();
}

Exercise _exercise(String id, ExerciseType type, String domain) {
  return Exercise(
    id: id,
    type: type,
    primaryConceptIds: const ['a'],
    difficulty: 1,
    domains: [domain],
    prompt: '$id prompt',
    choices: const ['yes', 'no'],
    answers: const ['yes'],
    explanation: '$id explanation',
  );
}

class _FakeLearningEngine extends LearningEngine {
  _FakeLearningEngine() : super(database: DatabaseService());

  @override
  Future<ConceptMastery> submitReview(ReviewResponse response) async {
    return ConceptMastery(conceptId: response.conceptId);
  }
}
