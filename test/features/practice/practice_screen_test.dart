import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/learning/learning_engine.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/core/models/review_response.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/practice/practice_providers.dart';
import 'package:ergo/features/practice/practice_screen.dart';
import 'package:ergo/features/practice/practice_session_controller.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _conceptNames = {
  'base_rates': 'Base Rates',
  'selection_bias': 'Selection Bias',
  'regression_to_mean': 'Regression to the Mean',
  'opportunity_cost': 'Opportunity Cost',
  'confounder': 'Confounder',
  'collider': 'Collider',
  'mediator': 'Mediator',
};

void main() {
  testWidgets('asks for confidence before revealing explanatory feedback',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'base_rates_medicine_001',
      type: ExerciseType.recognition,
      primaryConceptIds: const ['base_rates'],
      difficulty: 2,
      domains: const ['medicine'],
      prompt: 'What matters before interpreting a rare-disease test?',
      choices: const ['base_rates', 'selection_bias'],
      answers: const ['base_rates'],
      explanation: 'Prevalence supplies the prior odds.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'base_rates'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Question 1 of 1'), findsOneWidget);
    expect(find.text('How confident are you?'), findsOneWidget);
    expect(find.text('Check answer'), findsOneWidget);

    await tester.tap(find.text('Base Rates'));
    await tester.pump();
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pump();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Prevalence supplies the prior odds.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('generation captures a response then asks for self-assessment',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'abstraction_generation_001',
      type: ExerciseType.generation,
      primaryConceptIds: const ['abstraction'],
      difficulty: 2,
      domains: const ['software'],
      prompt: 'Create an abstraction for a repeated workflow.',
      explanation:
          'A strong answer names the recurring structure and the details it hides.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'abstraction'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Write your example'), findsOneWidget);
    expect(find.text('Compare response'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('free-response-field')),
      'A deployment pipeline hides the repeated release steps.',
    );
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Compare response'));
    await tester.pump();

    expect(find.text('Reflection guide'), findsOneWidget);
    expect(
      find.text(
        'A strong answer names the recurring structure and the details it hides.',
      ),
      findsOneWidget,
    );
    expect(find.text('Did your response demonstrate the pattern?'),
        findsOneWidget);
    expect(find.text('Yes, it fits'), findsOneWidget);
    expect(find.text('Not yet'), findsOneWidget);

    await tester.tap(find.text('Yes, it fits'));
    await tester.pump();
    expect(find.text('Self-assessed: matched'), findsOneWidget);
    expect(find.text('Finish session'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi-concept exercise accepts several labeled selections',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'synthesis_business_001',
      type: ExerciseType.multiConcept,
      primaryConceptIds: const ['regression_to_mean', 'selection_bias'],
      difficulty: 4,
      domains: const ['business'],
      prompt: 'Which abstractions jointly explain this outcome?',
      choices: const [
        'regression_to_mean',
        'selection_bias',
        'opportunity_cost',
      ],
      answers: const ['regression_to_mean', 'selection_bias'],
      explanation:
          'Selection on an extreme noisy result invokes both patterns.',
      payload: const {'max_selections': 3},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'regression_to_mean'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Select up to 3 concepts'), findsOneWidget);
    expect(find.text('0 selected'), findsOneWidget);
    await tester.tap(find.text('Regression to the Mean'));
    await tester.pump();
    await tester.tap(find.text('Selection Bias'));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pump();

    expect(find.text('Correct'), findsOneWidget);
    expect(
      find.text('Selection on an extreme noisy result invokes both patterns.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('explanation prompts mechanism retrieval before reflection',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'regression_explanation_001',
      type: ExerciseType.explanation,
      primaryConceptIds: const ['regression_to_mean'],
      difficulty: 3,
      domains: const ['statistics'],
      prompt: 'Explain the pattern without naming it.',
      explanation:
          'A strong explanation connects extreme observations, noise, and later less-extreme observations.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'regression_to_mean'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Write your explanation'), findsOneWidget);
    expect(
      find.text('Explain the mechanism in your own words…'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('free-response-field')),
      'An extreme result contains signal and noise; fresh noise is unlikely to be equally extreme.',
    );
    await tester.tap(find.text('50%'));
    await tester.pump();
    await tester.tap(find.text('Compare response'));
    await tester.pump();
    expect(find.text('Reflection guide'), findsOneWidget);
    await tester.tap(find.text('Not yet'));
    await tester.pump();
    expect(find.text('Self-assessed: needs work'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordering exposes labeled move controls and grades the sequence',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'abstraction_ordering_001',
      type: ExerciseType.ordering,
      primaryConceptIds: const ['abstraction'],
      difficulty: 2,
      domains: const ['design'],
      prompt: 'Arrange the modeling process.',
      choices: const [
        'Observe repeated details',
        'Use the compact model',
        'Identify shared structure',
      ],
      answers: const [
        'Observe repeated details',
        'Identify shared structure',
        'Use the compact model',
      ],
      explanation: 'Structure is identified before the model is used.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'abstraction'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Arrange from first to last'), findsOneWidget);
    expect(
      find.byTooltip('Move Identify shared structure up'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Move Identify shared structure up'));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Identify shared structure')).dy,
      lessThan(tester.getTopLeft(find.text('Use the compact model')).dy),
    );
    await tester.ensureVisible(find.text('75%'));
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pump();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Structure is identified before the model is used.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('causal structure renders readable diagrams as answer choices',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = Exercise(
      id: 'mediator_causal_001',
      type: ExerciseType.causalStructure,
      primaryConceptIds: const ['mediator'],
      difficulty: 3,
      domains: const ['business'],
      prompt:
          'Training improves skill, which improves output. Choose the structure.',
      choices: const ['chain', 'common_cause', 'collider'],
      answers: const ['chain'],
      explanation: 'Skill transmits part of the effect of training to output.',
      payload: const {
        'choice_diagrams': {
          'chain': 'X → Z → Y',
          'common_cause': 'X ← Z → Y',
          'collider': 'X → Z ← Y',
        },
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'mediator'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Choose the causal structure'), findsOneWidget);
    expect(find.text('X → Z → Y'), findsOneWidget);
    expect(find.text('X ← Z → Y'), findsOneWidget);
    expect(find.text('X → Z ← Y'), findsOneWidget);
    await tester.tap(find.text('X → Z → Y'));
    await tester.pump();
    await tester.ensureVisible(find.text('75%'));
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pump();

    expect(find.text('Correct'), findsOneWidget);
    expect(
        find.text('Skill transmits part of the effect of training to output.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('graph completion foregrounds the missing graph element',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = Exercise(
      id: 'mediator_graph_001',
      type: ExerciseType.graphCompletion,
      primaryConceptIds: const ['mediator'],
      difficulty: 3,
      domains: const ['biology'],
      prompt: 'Which abstraction completes this mechanistic graph?',
      choices: const ['confounder', 'mediator', 'collider'],
      answers: const ['mediator'],
      explanation: 'A mediator is the intermediate node on a causal path.',
      payload: const {
        'graph_template': 'Cause → ? → Outcome',
        'missing_kind': 'concept',
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceChoiceNamesProvider
              .overrideWithValue(const AsyncData(_conceptNames)),
          exercisesForConceptProvider.overrideWith(
            (ref, id) async => [exercise],
          ),
          practiceSessionControllerProvider.overrideWith(
            (ref, id) => PracticeSessionController(
              exercises: [exercise],
              learningEngine: _FakeLearningEngine(),
            ),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticeScreen(conceptId: 'mediator'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Complete the graph'), findsOneWidget);
    expect(find.text('Missing concept'), findsOneWidget);
    expect(find.text('Cause → ? → Outcome'), findsOneWidget);
    await tester.ensureVisible(find.text('Mediator'));
    await tester.tap(find.text('Mediator'));
    await tester.pump();
    await tester.ensureVisible(find.text('75%'));
    await tester.tap(find.text('75%'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pump();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('A mediator is the intermediate node on a causal path.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeLearningEngine extends LearningEngine {
  _FakeLearningEngine() : super(database: DatabaseService());

  @override
  Future<ConceptMastery> submitReview(ReviewResponse response) async {
    return ConceptMastery(conceptId: response.conceptId);
  }
}
