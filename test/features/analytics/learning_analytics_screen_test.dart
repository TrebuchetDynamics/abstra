import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/features/analytics/learning_analytics.dart';
import 'package:ergo/features/analytics/learning_analytics_providers.dart';
import 'package:ergo/features/analytics/learning_analytics_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows responsive mastery and transfer analytics',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.utc(2026, 2, 1);
    final stats = LearningAnalyticsSnapshot.build(
      concepts: const [
        Concept(
            id: 'a',
            name: 'A',
            domains: ['probability'],
            difficulty: 1,
            summary: 'A'),
        Concept(
            id: 'b',
            name: 'B',
            domains: ['systems'],
            difficulty: 1,
            summary: 'B'),
        Concept(
            id: 'c',
            name: 'C',
            domains: ['strategy'],
            difficulty: 1,
            summary: 'C'),
      ],
      masteries: [
        ConceptMastery(
          conceptId: 'a',
          exposureCount: 5,
          recognitionScore: 0.9,
          discriminationScore: 0.8,
          applicationScore: 0.7,
          transferScore: 0.6,
          retrievalStrength: 0.75,
          nextReviewAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      reviews: [
        ReviewResponse(
          exerciseId: 'one',
          conceptId: 'a',
          exerciseType: ExerciseType.application,
          domain: 'business',
          exerciseDifficulty: 2,
          correct: true,
          responseLatency: const Duration(seconds: 4),
          confidence: 0.75,
          reviewedAt: now,
        ),
        ReviewResponse(
          exerciseId: 'two',
          conceptId: 'a',
          exerciseType: ExerciseType.transfer,
          domain: 'medicine',
          exerciseDifficulty: 2,
          correct: false,
          responseLatency: const Duration(seconds: 6),
          confidence: 0.5,
          reviewedAt: now,
        ),
      ],
      now: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          learningAnalyticsProvider.overrideWith((ref) async => stats)
        ],
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LearningAnalyticsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LEARNING ANALYTICS'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('1 due'), findsOneWidget);
    expect(find.text('Learning quality'), findsOneWidget);
    expect(find.text('Transfer gap'), findsOneWidget);
    expect(find.text('Confidence calibration'), findsOneWidget);
    expect(find.text('Abstraction radar'), findsOneWidget);
    expect(find.text('Domain strengths'), findsOneWidget);
    expect(find.byKey(const Key('analytics-metric-grid')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
