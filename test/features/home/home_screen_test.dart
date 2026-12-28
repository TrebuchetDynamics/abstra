import 'package:ergo/core/models/category.dart';
import 'package:ergo/features/home/home_screen.dart';
import 'package:ergo/features/home/providers/home_provider.dart';
import 'package:ergo/features/home/providers/streak_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const category = Category(
    id: 'math',
    name: 'Mathematics',
    accentColor: '#2196F3',
    iconName: 'calculate',
  );
  const streak = StreakData(
    currentStreak: 3,
    bestStreak: 8,
    last14Days: [true, true, true],
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    required List<Category> categories,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) async => categories),
          streakProvider.overrideWith((ref) async => streak),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows category entry and current and best streaks',
      (tester) async {
    await pumpHome(tester, categories: const [category]);

    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Tap to review'), findsOneWidget);
    expect(find.text('3 days'), findsOneWidget);
    expect(find.text('Best: 8'), findsOneWidget);
  });

  testWidgets('shows the empty bookshelf state when there are no categories',
      (tester) async {
    await pumpHome(tester, categories: const []);

    expect(
      find.text('Your bookshelf is empty.\nDownload a subject to get started!'),
      findsOneWidget,
    );
    expect(find.text('Mathematics'), findsNothing);
  });
}
