import 'package:ergo/core/content/content_overlay.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/core/router/app_router.dart';
import 'package:ergo/features/gym/workout_controller.dart';
import 'package:ergo/core/drills/workout.dart';
import 'package:ergo/core/drills/station.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:ergo/l10n/language.dart';
import 'package:ergo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_utils.dart';

const _concept = Concept(
  id: 'base_rate',
  name: 'Tasa base',
  domains: ['probability', 'decision_making'],
  difficulty: 2,
  summary: '¿Con qué frecuencia sucede algo en todo el grupo?',
  applications: ['medicine', 'business'],
  tags: ['logic'],
);
const _other = Concept(
  id: 'opportunity_cost',
  name: 'Costo de oportunidad',
  domains: ['economics'],
  difficulty: 2,
  summary: 'El valor de la mejor alternativa que dejas pasar.',
);
final _exercise = Exercise(
  id: 'example',
  type: ExerciseType.recognition,
  primaryConceptIds: ['base_rate'],
  difficulty: 2,
  domains: ['probability'],
  prompt: '¿Qué frecuencia debes considerar?',
  choices: ['base_rate', 'opportunity_cost'],
  answers: ['base_rate'],
  explanation: 'La tasa base describe la frecuencia en todo el grupo.',
);
final _mastery = ConceptMastery(
  conceptId: _concept.id,
  exposureCount: 2,
  nextReviewAt: DateTime.utc(2025),
);
final _relationships = [
  for (final type in ConceptRelationshipType.values)
    ConceptRelationship(
        sourceConceptId: _concept.id, targetConceptId: _other.id, type: type),
];

class _PracticeDatabase extends MockDatabaseService {
  @override
  Future<Map<String, ContentOverlay>> getExerciseOverlays(String locale,
          {String? id}) async =>
      {};

  @override
  Future<ConceptMastery?> getConceptMastery(String conceptId) async => _mastery;

  @override
  Future<void> recordReview(
      ReviewResponse response, ConceptMastery mastery) async {}
}

Future<void> _open(WidgetTester tester, String path) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(overrides: [
    languagePolicyProvider
        .overrideWithValue(const LanguagePolicy(debug: true, preview: true)),
    initialLanguageProvider.overrideWithValue(AppLanguage.spanish),
    databaseServiceProvider.overrideWithValue(_PracticeDatabase()),
    gymOverviewProvider.overrideWith((_) async => GymOverview(
        levels: {for (final station in Station.values) station: 10},
        streak: 122,
        hasWorkout: false,
        finishedToday: true,
        practicing: const {})),
    conceptsProvider.overrideWith((_) async => [_concept, _other]),
    conceptProvider.overrideWith((_, id) async => _concept),
    exercisesProvider.overrideWith((_) async => [_exercise]),
    exercisesForConceptProvider.overrideWith((_, id) async => [_exercise]),
    conceptMasteriesProvider.overrideWith((_) async => [_mastery]),
    conceptMasteryProvider.overrideWith((_, id) async => _mastery),
    conceptRelationshipsProvider.overrideWith((_) async => _relationships),
    connectedConceptsProvider.overrideWith((_, id) async => [
          ConnectedConcept(
              originConceptId: id,
              concept: _other,
              relationship: _relationships.last),
        ]),
    reviewHistoryProvider.overrideWith((_) async => [
          ReviewResponse(
            exerciseId: _exercise.id,
            conceptId: _concept.id,
            exerciseType: _exercise.type,
            domain: 'probability',
            exerciseDifficulty: 2,
            correct: true,
            responseLatency: const Duration(seconds: 15),
            confidence: 0.75,
            reviewedAt: DateTime.utc(2026),
          ),
        ]),
  ]);
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);
  addTearDown(router.dispose);
  router.go(path);
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container, child: const AbstraApp()));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _scroll(WidgetTester tester) async {
  final vertical = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((state) => state.position.axis == Axis.vertical);
  if (vertical.isEmpty) return;
  final position = vertical.first.position;
  while (position.extentAfter > 1) {
    position.jumpTo((position.pixels + 450).clamp(0, position.maxScrollExtent));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
}

void main() {
  final labels = lookupAppLocalizations(const Locale('es'));
  for (final entry in {
    '/': labels.gymToday,
    '/library': labels.library,
    '/settings': labels.language,
    '/about': labels.about,
    '/skills': labels.skills,
    '/graph': labels.knowledgeGraph,
    '/search': labels.search,
    '/progress': labels.analyticsTitle,
    '/concept/base_rate': _concept.name,
    '/practice/base_rate': _exercise.prompt,
    '/onboarding': labels.gymIntro,
  }.entries) {
    testWidgets('Spanish at 360 dp and 200% text on ${entry.key}',
        (tester) async {
      await _open(tester, entry.key);
      expect(find.text(entry.value), findsWidgets);
      if (entry.key == '/onboarding') {
        expect(find.text(labels.gymStart), findsOneWidget);
      }
      if (entry.key == '/search') {
        await tester.enterText(find.byType(TextField), 'LOGICA');
        await tester.pumpAndSettle();
        expect(find.text(_concept.name), findsWidgets);
      }
      if (entry.key == '/graph') {
        await tester.tap(find.text(labels.list));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('knowledge-graph-list')), findsOneWidget);
      }
      if (entry.key == '/about') {
        await tester.scrollUntilVisible(find.text(labels.aboutCredit), 350);
        expect(
            labels.aboutCredit, allOf(contains('dev-Aatif'), contains('MIT')));
      }
      if (entry.key == '/practice/base_rate') {
        expect(find.text(_exercise.explanation), findsNothing);
        expect(find.text(_concept.id), findsNothing);
        for (final label in [
          _concept.name,
          labels.percent(75),
          labels.checkAnswer
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(find.text(labels.correct), findsOneWidget);
        expect(find.text(_exercise.explanation), findsOneWidget);
        await tester.tap(find.text(labels.finishSession));
        await tester.pumpAndSettle();
        expect(find.text(labels.correctTotal(1, 1)), findsOneWidget);
      }
      await _scroll(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
