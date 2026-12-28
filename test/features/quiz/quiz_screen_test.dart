import 'dart:async';
import 'dart:convert';

import 'package:ergo/core/audio/audio_service.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/features/quiz/quiz_screen.dart';

import '../../test_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

void main() {
  late MockDatabaseService databaseService;
  late MockDatabase database;
  late MockAudioService audioService;

  setUp(() {
    databaseService = MockDatabaseService();
    database = MockDatabase();
    audioService = MockAudioService();
    when(() => databaseService.db).thenReturn(database);
    when(() => audioService.playCorrect()).thenAnswer((_) async {});
    when(() => audioService.playIncorrect()).thenAnswer((_) async {});
    when(() => audioService.playLevelUp()).thenAnswer((_) async {});
    when(() => audioService.playMagicalStreak()).thenAnswer((_) async {});
    when(() => audioService.playClick()).thenAnswer((_) async {});
    when(() => database.query(
          'subjects',
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        )).thenAnswer((_) async => [
          {
            'id': 'subj_1',
            'category_id': 'cat_1',
            'name': 'Test Subject',
            'description': 'Test',
          }
        ]);
    when(() => database.query(
          'questions',
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        )).thenAnswer((_) async => [
          {
            'id': 'q1',
            'subject_id': 'subj_1',
            'text': 'What is 2 + 2?',
            'options': jsonEncode(['3', '4', '5']),
            'correct_index': 1,
          }
        ]);
  });

  testWidgets('confirmed Quit waits for attempt persistence before popping',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final insertStarted = Completer<void>();
    final completeInsert = Completer<int>();
    var attemptInserts = 0;
    when(() => database.insert('quiz_attempts', any())).thenAnswer((_) {
      attemptInserts++;
      insertStarted.complete();
      return completeInsert.future;
    });

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('Home route')),
        ),
        GoRoute(
          path: '/quiz',
          builder: (_, __) => const QuizScreen(
            subjectId: 'subj_1',
            colorHex: '#6750A4',
          ),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    router.push('/quiz');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Quick'), findsOneWidget);
    await tester.tap(find.text('Quick'));
    await tester.pump(const Duration(seconds: 1));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Quit Quiz?'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('What is 2 + 2?'), findsOneWidget);
    expect(attemptInserts, 0);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Quit Quiz?'), findsOneWidget);
    await tester.tap(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Quit'),
    ));
    await tester.pump();
    await insertStarted.future;
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('What is 2 + 2?'), findsOneWidget);
    expect(attemptInserts, 1);

    completeInsert.complete(1);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Home route'), findsOneWidget);
    expect(attemptInserts, 1);
    router.dispose();
  });

  testWidgets('AppBar Quit waits for attempt persistence before popping',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final insertStarted = Completer<void>();
    final completeInsert = Completer<int>();
    var attemptInserts = 0;
    when(() => database.insert('quiz_attempts', any())).thenAnswer((_) {
      attemptInserts++;
      insertStarted.complete();
      return completeInsert.future;
    });

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('Home route')),
        ),
        GoRoute(
          path: '/quiz',
          builder: (_, __) => const QuizScreen(
            subjectId: 'subj_1',
            colorHex: '#6750A4',
          ),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    router.push('/quiz');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Quick'), findsOneWidget);
    await tester.tap(find.text('Quick'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('What is 2 + 2?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Quit'));
    await tester.pump();
    await insertStarted.future;
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('What is 2 + 2?'), findsOneWidget);
    expect(attemptInserts, 1);

    completeInsert.complete(1);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Home route'), findsOneWidget);
    expect(attemptInserts, 1);
    router.dispose();
  });

  testWidgets('Quick mode submits an answer and shows the completed result',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    when(() => database.insert('answer_log', any())).thenAnswer((_) async => 1);
    when(() => database.insert('quiz_attempts', any()))
        .thenAnswer((_) async => 1);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('Home route')),
        ),
        GoRoute(
          path: '/quiz',
          builder: (_, __) => const QuizScreen(
            subjectId: 'subj_1',
            colorHex: '#6750A4',
          ),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    router.push('/quiz');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Quick'), findsOneWidget);
    await tester.tap(find.text('Quick'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Question 1 of 1'), findsOneWidget);
    expect(find.text('What is 2 + 2?'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Quiz Completed!'), findsOneWidget);
    expect(find.textContaining('Score: '), findsOneWidget);
    verify(() => database.insert('answer_log', any())).called(1);
    verify(() => database.insert('quiz_attempts', any())).called(1);
    await tester.pump(const Duration(seconds: 2));
    router.dispose();
  });

  testWidgets('installed quiz questions load and run from local SQLite',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    when(() => database.insert('answer_log', any())).thenAnswer((_) async => 1);
    when(() => database.insert('quiz_attempts', any()))
        .thenAnswer((_) async => 1);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('Home route')),
        GoRoute(
          path: '/quiz',
          builder: (_, __) => const QuizScreen(
            subjectId: 'subj_1',
            colorHex: '#6750A4',
          ),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    router.push('/quiz');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Quick'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('What is 2 + 2?'), findsOneWidget);
    await tester.tap(find.text('4'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Quiz Completed!'), findsOneWidget);
    verify(() => database.query(
          'questions',
          where: 'subject_id = ?',
          whereArgs: ['subj_1'],
        )).called(2);
    await tester.pump(const Duration(seconds: 2));
    router.dispose();
  });

  testWidgets('Panic timeout records a miss and shows the result',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    when(() => database.insert('answer_log', any())).thenAnswer((_) async => 1);
    when(() => database.insert('quiz_attempts', any()))
        .thenAnswer((_) async => 1);

    final router = GoRouter(
      initialLocation: '/quiz',
      routes: [
        GoRoute(
          path: '/quiz',
          builder: (_, __) => const QuizScreen(
            subjectId: 'subj_1',
            colorHex: '#6750A4',
            timerTickInterval: Duration(milliseconds: 1),
          ),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('Panic!'));
    await tester.tap(find.text('Start Quiz'));
    await tester.pump();
    expect(find.text('What is 2 + 2?'), findsOneWidget);

    for (var i = 0;
        i < 8 && find.text('Quiz Completed!').evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }

    expect(find.text('Quiz Completed!'), findsOneWidget);
    expect(find.text('Score: 0 / 1'), findsOneWidget);
    verify(() => database.insert('answer_log', any())).called(1);
    verify(() => database.insert('quiz_attempts', any())).called(1);
    router.dispose();
  });
}
