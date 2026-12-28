import 'package:ergo/features/history/history_screen.dart';
import 'package:ergo/features/history/providers/history_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HistoryStats stats({required int quizzes, required bool withCategory}) =>
      HistoryStats(
        recentAttempts: [],
        heatMapData: {},
        globalAccuracy: quizzes > 0 ? 0.8 : 0,
        totalQuizzesTaken: quizzes,
        totalQuestionsAnswered: quizzes * 10,
        averageTimePerQuestion: quizzes > 0 ? 6 : 0,
        bestScorePercentage: quizzes > 0 ? 0.8 : 0,
        movingAverageScoring: quizzes > 0 ? [0.8] : [],
        categoryBreakdown: withCategory
            ? {
                'history': CategoryStats(
                  categoryName: 'History',
                  quizCount: quizzes,
                  accuracy: 0.8,
                  avgTime: 6,
                ),
              }
            : {},
      );

  Future<ProviderContainer> pumpHistoryScreen(
    WidgetTester tester, {
    bool noData = false,
  }) async {
    final container = ProviderContainer(
      overrides: [
        historyProvider.overrideWith((ref) async {
          final selected = ref.watch(selectedCategoryProvider);
          if (noData) return stats(quizzes: 0, withCategory: false);
          if (selected == 'science') {
            return stats(quizzes: 0, withCategory: false);
          }
          return stats(quizzes: 1, withCategory: true);
        }),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    return container;
  }

  testWidgets('shows an empty state for a filtered category without attempts',
      (tester) async {
    final container = await pumpHistoryScreen(tester);

    expect(find.text('Quizzes'), findsOneWidget);
    container.read(selectedCategoryProvider.notifier).state = 'science';
    await tester.pump();
    await tester.pump();

    expect(find.text('No quiz attempts in this category yet.'), findsOneWidget);
    expect(find.text('Overview'), findsNothing);
    expect(find.text('Quizzes'), findsNothing);
    container.dispose();
  });

  testWidgets('shows analytics for a category with attempts', (tester) async {
    final container = await pumpHistoryScreen(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'History'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Quizzes'), findsOneWidget);
    expect(find.text('No quiz attempts in this category yet.'), findsNothing);
    container.dispose();
  });

  testWidgets('preserves the all-category no-data state', (tester) async {
    final container = await pumpHistoryScreen(tester, noData: true);

    expect(find.text('No Data Yet'), findsOneWidget);
    expect(find.text('No quiz attempts in this category yet.'), findsNothing);
    container.dispose();
  });
}
