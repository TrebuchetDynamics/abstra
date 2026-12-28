import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/daily/daily_practice_screen.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/practice/practice_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late DatabaseService database;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = DatabaseService();
    await database.init(
        path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
    for (final id in ['a', 'b']) {
      await database.upsertConcept(Concept(
        id: id,
        name: 'Concept $id',
        domains: const ['logic'],
        difficulty: 1,
        summary: 'Test concept $id',
      ));
    }
    for (final id in ['a1', 'a2', 'b1']) {
      await database.upsertExercise(Exercise(
        id: id,
        type: ExerciseType.recognition,
        primaryConceptIds: [id[0]],
        difficulty: 1,
        domains: const ['logic'],
        prompt: 'Prompt $id',
        choices: const ['yes', 'no'],
        answers: const ['yes'],
        explanation: 'Explanation $id',
      ));
    }
  });
  tearDown(() => database.close());

  for (final daily in [true, false]) {
    final kind = daily ? 'daily' : 'single-concept';
    testWidgets(
        '$kind keeps its original questions and feedback across saves and refreshes',
        (tester) async {
      final container = ProviderContainer(overrides: [
        databaseServiceProvider.overrideWithValue(database),
      ]);
      addTearDown(container.dispose);

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: daily
              ? const DailyPracticeScreen()
              : const PracticeScreen(conceptId: 'a'),
        ),
      ));
      await tester.pumpAndSettle();
      final original =
          tester.widget<PracticeSessionView>(find.byType(PracticeSessionView));
      final second = daily ? 'b1' : 'a2';
      expect(original.state.exercises.map((e) => e.id), ['a1', second]);
      expect(find.text('Question 1 of 2'), findsOneWidget);
      expect(find.text('Explanation a1'), findsNothing);

      await _answer(tester);
      expect((await database.getReviewHistoryAll()).map((r) => r.exerciseId),
          ['a1']);
      expect(find.text('Explanation a1'), findsOneWidget,
          reason:
              'A saved review must leave question 1 and its feedback visible.');

      // The preview can change, even to an empty plan. The live session cannot.
      if (daily) {
        container.invalidate(dailySessionPlanProvider);
      } else {
        container.invalidate(exercisesForConceptProvider('a'));
      }
      await tester.pumpAndSettle();
      expect(find.text('Explanation a1'), findsOneWidget,
          reason: 'Refreshing the source must not restart an active session.');
      expect(
          tester
              .widget<PracticeSessionView>(find.byType(PracticeSessionView))
              .controller,
          same(original.controller));
      await tester.tap(find.text('Next question'));
      await tester.pumpAndSettle();
      expect(find.text('Question 2 of 2'), findsOneWidget);
      expect(find.text('Prompt $second'), findsOneWidget);

      await _answer(tester);
      expect(find.text('Explanation $second'), findsOneWidget);
      await tester.tap(find.text('Finish session'));
      await tester.pumpAndSettle();
      expect(find.text('Session complete'), findsOneWidget);
      final reviews = await database.getReviewHistoryAll();
      expect(reviews.map((r) => r.exerciseId), unorderedEquals(['a1', second]));
      expect(reviews.every((r) => r.correct && r.confidence == 0.75), isTrue);
      expect((await database.getConceptMastery('a'))!.exposureCount,
          daily ? 1 : 2);
    });
  }
}

Future<void> _answer(WidgetTester tester) async {
  for (final label in ['Yes', '75%', 'Check answer']) {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }
}
