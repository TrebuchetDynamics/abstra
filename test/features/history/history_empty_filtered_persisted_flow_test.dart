import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/features/history/history_screen.dart';
import 'package:ergo/features/history/providers/history_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('shows real SQLite all-category and unmatched-category states',
      (tester) async {
    final database = DatabaseService();
    addTearDown(database.close);
    await tester.runAsync(() async {
      await database.init(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
      );
    });

    final categories = await tester.runAsync(
      () => database.db.query('categories', limit: 1),
    );
    expect(categories, isNotEmpty);
    final categoryId = categories!.single['id'] as String;

    final container = ProviderContainer(
      overrides: [databaseServiceProvider.overrideWithValue(database)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    for (var i = 0;
        i < 20 && find.text('No Data Yet').evaluate().isEmpty;
        i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    expect(find.text('No Data Yet'), findsOneWidget);
    expect(find.text('Complete some quizzes to build your analytics!'),
        findsOneWidget);

    await tester.runAsync(() async {
      await database.db.insert('quiz_attempts', {
        'id': 'filter-option-attempt',
        'category_id': categoryId,
        'date': DateTime.now().millisecondsSinceEpoch,
        'score': 1,
        'total_questions': 1,
        'time_taken': 10,
        'missed_question_ids': '[]',
      });
    });
    container.invalidate(historyProvider);
    for (var i = 0; i < 20 && find.text('Overview').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    expect(
        find.widgetWithText(FilterChip, categories!.single['name'] as String),
        findsOneWidget);
    await tester.tap(
        find.widgetWithText(FilterChip, categories.single['name'] as String));
    await tester.pump();
    expect(container.read(selectedCategoryProvider), categoryId);

    await tester.runAsync(() async {
      await database.db.delete(
        'quiz_attempts',
        where: 'id = ?',
        whereArgs: ['filter-option-attempt'],
      );
    });
    container.invalidate(historyProvider);
    for (var i = 0;
        i < 20 &&
            find
                .text('No quiz attempts in this category yet.')
                .evaluate()
                .isEmpty;
        i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    expect(find.text('No quiz attempts in this category yet.'), findsOneWidget);
    expect(find.text('No Data Yet'), findsNothing);
    expect(find.text('Overview'), findsNothing);
    expect(find.text('Quizzes'), findsNothing);
  });
}
