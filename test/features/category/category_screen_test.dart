import 'dart:async';

import 'package:ergo/core/models/subject.dart';
import 'package:ergo/features/category/category_screen.dart';
import 'package:ergo/features/category/providers/category_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const subject = Subject(
    id: 'subject-1',
    categoryId: 'category-1',
    name: 'World History',
  );

  Future<void> pumpCategory(
    WidgetTester tester, {
    required Future<int> Function(String subjectId) questionCount,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectsProvider.overrideWith((ref, categoryId) async => [subject]),
          questionCountProvider.overrideWith(
            (ref, subjectId) => questionCount(subjectId),
          ),
        ],
        child: const MaterialApp(
          home: CategoryScreen(categoryId: 'category-1', colorHex: '#2196F3'),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows a loading label while the count is pending',
      (tester) async {
    final count = Completer<int>();
    await pumpCategory(tester, questionCount: (_) => count.future);

    expect(find.text('Loading questions…'), findsOneWidget);
    expect(find.text('0 questions'), findsNothing);
  });

  testWidgets('shows the successful count with the existing wording',
      (tester) async {
    await pumpCategory(tester, questionCount: (_) async => 12);
    await tester.pumpAndSettle();

    expect(find.text('12 questions'), findsOneWidget);
  });

  testWidgets('shows an unavailable label when the count fails',
      (tester) async {
    await pumpCategory(
      tester,
      questionCount: (_) async => throw Exception('count failed'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Questions unavailable'), findsOneWidget);
    expect(find.text('0 questions'), findsNothing);
  });
}
