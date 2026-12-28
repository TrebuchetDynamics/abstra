import 'dart:convert';

import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/core/router/app_router.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/daily/daily_practice_screen.dart';
import 'package:ergo/features/practice/practice_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:ergo/l10n/language.dart';
import 'package:ergo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../fixtures/overlay_sample.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentPack core;
  late DatabaseService database;
  late ProviderContainer container;
  setUpAll(() async {
    sqfliteFfiInit();
    core = await BundledContentPackLoader(bundle: rootBundle)
        .load('assets/packs/core-reasoning');
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = DatabaseService();
    await database.init(
        path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
    addTearDown(database.close);
  });

  Future<void> open(WidgetTester tester, String route, Set<ExerciseType> types,
      {AppLanguage language = AppLanguage.english, bool debug = true}) async {
    await database.installContentPack(overlaySample(core, types));
    container = ProviderContainer(overrides: [
      // The archived screen has no production route. Keep the regression
      // against its original plan and session providers in an isolated router.
      if (route == '/daily/practice')
        appRouterProvider.overrideWith((_) => GoRouter(
                initialLocation: route,
                routes: [
                  GoRoute(
                      path: route,
                      builder: (_, __) => const DailyPracticeScreen())
                ])),

      databaseServiceProvider.overrideWithValue(database),
      languagePolicyProvider
          .overrideWithValue(LanguagePolicy(debug: debug, preview: true)),
      initialLanguageProvider.overrideWithValue(language),
    ]);
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    router.go(route);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const AbstraApp()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  PracticeSessionView view(WidgetTester tester) =>
      tester.widget<PracticeSessionView>(find.byType(PracticeSessionView));

  Future<void> switchTo(WidgetTester tester, AppLanguage language) async {
    expect(await container.read(languageProvider.notifier).select(language),
        isTrue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'daily session keeps choices, confidence, explanation and plan across languages',
      (tester) async {
    await open(tester, '/daily/practice', {
      ExerciseType.recognition,
      ExerciseType.application,
      ExerciseType.explanation,
    });
    final first = view(tester);
    final plan = container.read(activeDailyPlanProvider).requireValue;
    expect(first.state.exercises.map((e) => e.id), [
      'abstraction_software_001',
      'opportunity_cost_explanation_001',
      'probability_application_001',
    ]);
    final source = first.state.currentExercise;
    final spanish = core.exerciseOverlays
        .singleWhere((o) => o.id == source.id)
        .translateExercise(source);
    expect(find.text(source.prompt), findsOneWidget);
    expect(find.text(source.explanation), findsNothing);
    await tap(tester, find.text('Abstraction'));
    await tap(tester, find.text('75%'));
    await switchTo(tester, AppLanguage.spanish);

    final switched = view(tester);
    expect(switched.controller, same(first.controller));
    expect(switched.state.currentExercise, same(source));
    expect(switched.state.presentedChoices, first.state.presentedChoices);
    expect(switched.state.selectedChoice, 'abstraction');
    expect(switched.state.confidence, .75);
    expect(find.text('Pregunta 1 de 3'), findsOneWidget);
    expect(find.text(spanish.prompt), findsOneWidget);
    expect(find.text(source.prompt), findsNothing);
    expect(find.text(spanish.explanation), findsNothing);
    final positions = [
      for (final id in first.state.presentedChoices)
        tester.getTopLeft(find.text(spanish.choiceLabels[id]!)).dy,
    ];
    expect(positions, orderedEquals(positions.toList()..sort()));
    await tap(tester, find.text('Comprobar mi respuesta'));
    expect(find.text(spanish.explanation), findsOneWidget);
    expect(view(tester).state.wasCorrect, isTrue);
    expect((await database.getReviewHistoryAll()).single.confidence, .75);

    await switchTo(tester, AppLanguage.english);
    expect(container.read(activeDailyPlanProvider).requireValue, same(plan));
    expect(view(tester).controller, same(first.controller));
    expect(find.text(source.explanation), findsOneWidget);
    expect(find.text(spanish.explanation), findsNothing);
    await tap(tester, find.text('Next question'));
    expect(find.text('Question 2 of 3'), findsOneWidget);
    expect(view(tester).state.currentExercise, same(first.state.exercises[1]));
    expect(await database.getReviewHistoryAll(), hasLength(1));
  });

  testWidgets(
      'a Spanish start keeps typed text, cursor and self-assessment across switches',
      (tester) async {
    await open(tester, '/practice/abstraction', {ExerciseType.generation},
        language: AppLanguage.spanish);
    final first = view(tester);
    final source = first.state.currentExercise;
    expect(source.prompt, startsWith('Think of a repeated workflow'));
    expect(source.source, same(source));
    expect(find.textContaining('Piensa en una tarea'), findsOneWidget);
    final field = find.byKey(const Key('free-response-field'));
    const draft = 'Un botón guarda el archivo y oculta los pasos de escritura.';
    await tester.enterText(field, draft);
    final editing =
        tester.widget<EditableText>(find.byType(EditableText)).controller;
    editing.selection = const TextSelection.collapsed(offset: 9);
    await tester.pump();
    await switchTo(tester, AppLanguage.english);
    final current =
        tester.widget<EditableText>(find.byType(EditableText)).controller;
    expect(current, same(editing));
    expect(current.selection.baseOffset, 9);
    expect(current.text, draft);
    expect(view(tester).state.freeResponse, draft);
    expect(find.text(source.prompt), findsOneWidget);
    expect(find.text(source.explanation), findsNothing);
    await tap(tester, find.text('75%'));
    await tap(tester, find.text('Compare response'));
    expect(find.text(source.explanation), findsOneWidget);
    await switchTo(tester, AppLanguage.spanish);
    expect(view(tester).controller, same(first.controller));
    expect(view(tester).state.canSelfAssess, isTrue);
    expect(view(tester).state.freeResponse, draft);
    expect(view(tester).state.confidence, .75);
    expect(find.textContaining('Identifica qué se repite'), findsOneWidget);
    expect(await database.getReviewHistoryAll(), isEmpty);
    await tap(tester, find.text('Sí, coincide'));
    expect((await database.getReviewHistoryAll()).single.exerciseId, source.id);
  });

  testWidgets('System follows device changes without losing a reordered answer',
      (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await open(tester, '/practice/opportunity_cost', {ExerciseType.ordering},
        language: AppLanguage.system);
    final first = view(tester);
    final source = first.state.currentExercise;
    final translated =
        await container.read(exerciseRepositoryProvider).getById(source.id);
    final labels = lookupAppLocalizations(const Locale('es'));
    final firstLabel = translated!.choiceLabels[source.choices.first]!;
    expect(find.text(firstLabel), findsOneWidget);
    await tap(tester, find.byTooltip(labels.moveDown(firstLabel)));
    final changed = view(tester).state.orderedChoices;
    expect(changed[1], source.choices.first);
    expect(changed, isNot(source.choices));
    tester.platformDispatcher.localesTestValue = [const Locale('en', 'US')];
    await tester.pumpAndSettle();
    expect(container.read(activeLocaleProvider).languageCode, 'en');
    expect(view(tester).controller, same(first.controller));
    expect(view(tester).state.orderedChoices, changed);
    expect(find.text(firstLabel), findsNothing);
    expect(find.text(source.choices.first), findsOneWidget);
    expect(tester.getTopLeft(find.text(changed[0])).dy,
        lessThan(tester.getTopLeft(find.text(changed[1])).dy));
  });

  testWidgets('release policy keeps Spanish content off on an es-MX device',
      (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('es', 'MX')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await open(tester, '/practice/abstraction', {ExerciseType.recognition},
        language: AppLanguage.spanish, debug: false);
    expect(container.read(activeLocaleProvider), const Locale('en'));
    expect(find.text('Abstraction'), findsOneWidget);
    expect(find.text('Abstracción'), findsNothing);
    expect(find.textContaining('An API exposes'), findsOneWidget);
    expect(
        await container
            .read(languageProvider.notifier)
            .select(AppLanguage.spanish),
        isFalse);
    expect((await container.read(conceptProvider('probability').future))?.name,
        'Probability');
  });
  testWidgets(
      'translated graph prompt uses the current concept name and source ID',
      (tester) async {
    await open(tester, '/practice/abstraction', {ExerciseType.graphCompletion},
        language: AppLanguage.spanish);
    final source = view(tester).state.currentExercise;
    expect(find.textContaining('Detalles que se repiten'), findsOneWidget);
    expect(find.text(source.graphTemplate!), findsNothing);
    final overlay = (await database.getConceptOverlays('es'))['abstraction']!;
    await database.db.update(
        'concept_translations',
        {
          'fields':
              jsonEncode({...overlay.fields, 'name': 'Abstracción de datos'}),
        },
        where: 'concept_id = ? AND locale = ?',
        whereArgs: ['abstraction', 'es']);
    container.invalidate(conceptsProvider);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Abstracción de datos'));
    expect(view(tester).state.selectedChoice, 'abstraction');
    await switchTo(tester, AppLanguage.english);
    expect(find.text(source.graphTemplate!), findsOneWidget);
    expect(view(tester).state.selectedChoice, 'abstraction');
  });

  testWidgets(
      'multi-concept labels preserve both selections and credit each concept once',
      (tester) async {
    await open(tester, '/practice/abstraction', {ExerciseType.multiConcept},
        language: AppLanguage.spanish);
    await tap(tester, find.text('Abstracción'));
    await tap(tester, find.text('Costo de oportunidad'));
    await switchTo(tester, AppLanguage.english);
    expect(view(tester).state.selectedChoices,
        ['abstraction', 'opportunity_cost']);
    await tap(tester, find.text('75%'));
    await tap(tester, find.text('Check answer'));
    await switchTo(tester, AppLanguage.spanish);
    expect(view(tester).state.wasCorrect, isTrue);
    expect((await database.getReviewHistoryAll()).map((r) => r.conceptId),
        unorderedEquals(['abstraction', 'opportunity_cost']));
  });

  testWidgets(
      'a translated causal diagram stays on the correct shuffled choice',
      (tester) async {
    await open(tester, '/practice/causation', {ExerciseType.causalStructure},
        language: AppLanguage.spanish);
    final button = find.ancestor(
        of: find.text('Causa común'), matching: find.byType(OutlinedButton));
    expect(find.descendant(of: button, matching: find.text('X ← Z → Y')),
        findsOneWidget);
    await tap(tester, button);
    expect(view(tester).state.selectedChoice, 'common_cause');
    await switchTo(tester, AppLanguage.english);
    await tap(tester, find.text('75%'));
    await tap(tester, find.text('Check answer'));
    expect((await database.getReviewHistoryAll()).single.correct, isTrue);
  });
}
