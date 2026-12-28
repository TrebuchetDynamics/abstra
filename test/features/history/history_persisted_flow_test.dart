import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/features/history/history_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('renders a quiz attempt loaded from local SQLite',
      (tester) async {
    final database = DatabaseService();
    addTearDown(database.close);
    final attemptDate = DateTime.now();
    await tester.runAsync(() async {
      await database.init(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
      );

      final categories = await database.db.query('categories', limit: 1);
      expect(categories, isNotEmpty);
      final categoryId = categories.single['id'] as String;

      await database.db.insert('quiz_attempts', {
        'id': 'persisted-analytics-attempt',
        'category_id': categoryId,
        'date': attemptDate.millisecondsSinceEpoch,
        'score': 4,
        'total_questions': 5,
        'time_taken': 60,
        'missed_question_ids': '[]',
      });
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseServiceProvider.overrideWithValue(database)],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    for (var i = 0; i < 20 && find.text('Overview').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Quizzes'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('80.0%'), findsOneWidget);
    expect(find.text('Questions'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });
}
