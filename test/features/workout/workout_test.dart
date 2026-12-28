import 'dart:io';

import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/drills/claim.dart';
import 'package:ergo/core/drills/estimate.dart';
import 'package:ergo/core/drills/hold.dart';
import 'package:ergo/core/drills/round.dart';
import 'package:ergo/core/drills/rule.dart';
import 'package:ergo/core/drills/station.dart';
import 'package:ergo/core/drills/workout.dart';
import 'package:ergo/core/router/app_router.dart';
import 'package:ergo/features/gym/drill_controls.dart';
import 'package:ergo/features/gym/drill_copy.dart';
import 'package:ergo/features/gym/feedback.dart';
import 'package:ergo/features/gym/workout_controller.dart';
import 'package:ergo/l10n/gym_labels.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:ergo/l10n/language.dart';
import 'package:ergo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoNetwork extends HttpOverrides {
  int attempts = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Workouts must be playable offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    // Exercise real number and translation widths on compact screens.
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'));
    await font.load();
  });
  test('the offline app manifest requires no network permission', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, isNot(contains('android.permission.INTERNET')));
  });

  late DatabaseService database;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = DatabaseService();
    await database.init(
        path: inMemoryDatabasePath, factory: databaseFactoryFfiNoIsolate);
    addTearDown(database.close);
  });

  Future<void> open(WidgetTester tester,
      {required AppLanguage language,
      int seed = 1,
      double textSize = 1,
      bool reduced = false,
      double bottom = 48,
      bool returning = false,
      bool settle = true,
      Station? solo}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.viewPadding = FakeViewPadding(top: 24, bottom: bottom);
    tester.view.padding = FakeViewPadding(top: 24, bottom: bottom);
    tester.platformDispatcher.platformBrightnessTestValue =
        language == AppLanguage.spanish ? Brightness.dark : Brightness.light;
    tester.platformDispatcher.localesTestValue = [
      language == AppLanguage.spanish
          ? const Locale('es', 'MX')
          : const Locale('en', 'US')
    ];
    tester.platformDispatcher.textScaleFactorTestValue = textSize;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduced);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    if (returning) {
      SharedPreferences.setMockInitialValues({'onboarding_complete': true});
    }
    container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(database),
      languagePolicyProvider
          .overrideWithValue(const LanguagePolicy(debug: true, preview: true)),
      initialLanguageProvider.overrideWithValue(language),
      workoutSeedProvider.overrideWithValue(() => seed),
      workoutClockProvider
          .overrideWithValue(() => DateTime(2026, 12, 28, 22, 30)),
    ]);
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    if (solo != null) router.goNamed('workout', extra: solo);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const AbstraApp()));
    if (settle) await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Workout run([Station? solo]) =>
      container.read(workoutProvider(solo)).requireValue;
  String accessible(WidgetTester tester) => tester.semantics
      .simulatedAccessibilityTraversal()
      .map((n) => [n.label, n.value, n.hint, n.tooltip].join(' '))
      .join('\n');
  void hidden(WidgetTester tester, String message) {
    expect(find.textContaining(message), findsNothing);
    expect(accessible(tester), isNot(contains(message)));
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final finder = find.text(label);
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> enter(WidgetTester tester, String digits,
      {bool viaSemantics = false}) async {
    for (final digit in digits.split('')) {
      final key = find.descendant(
          of: find.byType(NumberPad), matching: find.text(digit));
      expect(key, findsOneWidget);
      await tester.ensureVisible(key);
      await tester.pumpAndSettle();
      if (viaSemantics) {
        tester.semantics.tap(find.semantics.byLabel(digit));
      } else {
        await tester.tap(key);
      }
      await tester.pumpAndSettle();
    }
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(EditableText), findsNothing);
  }

  void fits(WidgetTester tester, {double bottom = 48}) {
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsNothing);
    for (final finder in [
      find.byType(DrillButton),
      find.byType(NumberPad),
      find.byType(IconButton)
    ]) {
      for (final widget in finder.evaluate()) {
        final rect = tester.getRect(find.byWidget(widget.widget));
        expect(rect.top, greaterThanOrEqualTo(24));
        expect(rect.bottom, lessThanOrEqualTo(640 - bottom));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
    }
  }

  Future<void> play(WidgetTester tester, AppLanguage language,
      {bool switchHalfway = false, bool viaSemantics = false}) async {
    Future<void> activate(String label) async {
      if (!viaSemantics) return tap(tester, label);
      tester.semantics.tap(find.semantics.byLabel(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await open(tester,
        language: language, reduced: language == AppLanguage.spanish);
    var s = lookupAppLocalizations(language.locale!);
    final numbers = GymNumbers(const Locale('en', 'US'));
    await activate(s.gymStart);
    for (final (index, station) in workoutOrder.indexed) {
      fits(tester);
      final current = run();
      expect(current.puzzle.station, station);
      expect(current.position, index);
      expect(current.result, isNull);
      expect(accessible(tester), contains(s.gymRound(index + 1, 7)));
      hidden(tester, s.gymPassed);
      hidden(tester, s.gymMissed);
      switch (current.puzzle) {
        case Estimate puzzle:
          final exact = numbers.value(puzzle.exact);
          hidden(tester, s.gymExact(exact));
          hidden(tester, numbers.tip(s, puzzle));
          hidden(tester, exact);
          expect(accessible(tester), contains(numbers.spoken(s, puzzle)));
          await enter(tester, puzzle.exact.round().toString(),
              viaSemantics: viaSemantics);
          if (index == 0 && !viaSemantics) {
            await tester.tap(find.text(s.gymCommit));
            await tester.tap(find.text(s.gymCommit));
            await tester.pumpAndSettle();
          } else {
            await activate(s.gymCommit);
          }
          expect(find.text(s.gymExact(exact)), findsOneWidget);
          expect(find.text(numbers.tip(s, puzzle)), findsOneWidget);
          expect(
              accessible(tester),
              contains(s.gymScale(
                  exact,
                  exact,
                  numbers.value(puzzle.exact * (1 - puzzle.tolerance / 100), 3),
                  numbers.value(
                      puzzle.exact * (1 + puzzle.tolerance / 100), 3))));
        case Hold puzzle:
          for (var i = 0; i <= puzzle.steps.length; i++) {
            fits(tester);
            expect(find.byType(PuzzleNumber), findsOneWidget);
            expect(
                tester.widget<PuzzleNumber>(find.byType(PuzzleNumber)).value,
                i == 0
                    ? '${puzzle.start}'
                    : '${puzzle.steps[i - 1].operation.symbol} ${puzzle.steps[i - 1].operand}');
            expect(
                accessible(tester),
                contains(i == 0
                    ? s.gymHoldStartValue(puzzle.start.toString())
                    : s.operation(puzzle.steps[i - 1])));
            if (i > 0) {
              hidden(tester, s.gymHoldStartValue(puzzle.start.toString()));
            }
            if (viaSemantics) {
              tester.semantics.tap(
                  find.semantics.byLabel(RegExp(RegExp.escape(s.gymHoldTap))));
            } else {
              await tester.tapAt(const Offset(180, 344));
            }
            await tester.pumpAndSettle();
          }
          fits(tester);
          expect(find.text(s.gymHoldPrompt), findsOneWidget);
          final answer = puzzle.totals.last.toString();
          hidden(tester, s.gymHoldAnswer(answer, answer));
          expect(find.text(answer), findsNothing);
          await enter(tester, answer, viaSemantics: viaSemantics);
          await activate(s.gymCommit);
          expect(find.text(s.gymHoldAnswer(answer, answer)), findsOneWidget);
          expect(
              accessible(tester),
              contains(s.gymHoldLine(
                  1,
                  puzzle.start.toString(),
                  s.operation(puzzle.steps.first),
                  puzzle.totals[1].toString())));
        case ClaimPuzzle(:final claim):
          hidden(tester, s.proof(claim));
          expect(find.text(s.claimText(claim)), findsOneWidget);
          await enter(tester, '2', viaSemantics: viaSemantics);
          if (switchHalfway) {
            await container
                .read(languageProvider.notifier)
                .select(AppLanguage.spanish);
            await tester.pumpAndSettle();
            s = lookupAppLocalizations(const Locale('es'));
            expect(run().attemptId, current.attemptId);
            expect((run().draft as ClaimDraft).entry, '2');
            expect(find.text(s.claimText(claim)), findsOneWidget);
          }
          await activate(s.gymTry);
          expect(find.text(s.worked(claim, 2)), findsOneWidget);
          hidden(tester, s.proof(claim));
          if (claim.counterexample == null) {
            await activate(s.gymAlways);
          } else {
            await enter(tester, claim.counterexample.toString(),
                viaSemantics: viaSemantics);
            await activate(s.gymTry);
          }
          expect(find.text(s.proof(claim)), findsOneWidget);
          expect(accessible(tester), contains(s.proof(claim)));
        case RulePuzzle puzzle:
          hidden(tester, s.ruleText(puzzle.rule));
          final testButton = find.widgetWithText(DrillButton, s.gymTest);
          expect(tester.widget<DrillButton>(testButton).onTap, isNull);
          expect(find.text(s.gymChangeNumbers), findsOneWidget);
          final wheel = find.semantics.byLabel(s.gymWheel(1));
          tester.semantics.increase(wheel);
          await tester.pumpAndSettle();
          expect((run().draft as RuleDraft).wheels.$1, puzzle.example.$1 + 1);
          expect(tester.widget<DrillButton>(testButton).onTap, isNotNull);
          tester.semantics.decrease(wheel);
          await tester.pumpAndSettle();
          expect((run().draft as RuleDraft).wheels, puzzle.example);
          tester.semantics.tap(wheel);
          await tester.pumpAndSettle();
          fits(tester);
          await enter(tester, '22', viaSemantics: viaSemantics);
          await activate(s.gymWheelSet);
          expect((run().draft as RuleDraft).wheels.$1, 22);
          await activate(s.gymTest);
          final draft = run().draft as RuleDraft;
          final accepted = puzzle.rule.accepts(draft.wheels);
          expect(accessible(tester),
              contains(accepted ? s.gymFits : s.gymDoesNotFit));
          await activate(s.gymKnow);
          final exam = puzzle.exam(draft.probes);
          for (final triple in exam) {
            fits(tester);
            hidden(tester, s.ruleText(puzzle.rule));
            hidden(tester, s.gymRuleScore(6));
            expect(accessible(tester), contains(s.spokenTriple(triple)));
            await activate(
                puzzle.rule.accepts(triple) ? s.gymFits : s.gymDoesNotFit);
          }
          expect(find.text(s.ruleText(puzzle.rule)), findsOneWidget);
          expect(find.text(s.gymRuleScore(6)), findsOneWidget);
      }
      fits(tester);
      expect(run().result?.passed, isTrue);
      expect(
          await database.db
              .query('drill_attempts', where: 'graded_at IS NOT NULL'),
          hasLength(index + 1));
      await activate(index == 6 ? s.gymResults : s.gymNext);
    }
    expect(find.text(s.gymComplete), findsOneWidget);
    expect(find.text(s.gymPassCount(7, 7)), findsOneWidget);
    await activate(s.gymDone);
    expect(find.text(s.gymAgain), findsOneWidget);
    expect(find.text(s.gymStreak(1)), findsOneWidget);
    expect(find.text(s.level(8)), findsOneWidget);
    expect(find.text(s.level(6)), findsOneWidget);
    expect(find.text(s.level(4)), findsNWidgets(2));
    expect(await database.db.query('workouts'), hasLength(1));
    expect(await database.db.query('review_history'), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  }

  for (final language in [AppLanguage.english, AppLanguage.spanish]) {
    testWidgets(
        'full offline workout with real providers, safe insets and semantics in ${language.name}',
        (tester) async {
      final block = _NoNetwork();
      await HttpOverrides.runWithHttpOverrides(
          () => play(tester, language), block);
      expect(block.attempts, 0);
    });
    testWidgets(
        'all seven rounds through accessibility actions in ${language.name}',
        (tester) async {
      await play(tester, language, viaSemantics: true);
    });
  }
  testWidgets('changing language after entering a claim preserves the workout',
      (tester) async {
    await play(tester, AppLanguage.english, switchHalfway: true);
  });

  testWidgets(
      'gesture navigation, close, Android back and regional change keep a draft and reveal',
      (tester) async {
    final s = lookupAppLocalizations(const Locale('en'));
    await open(tester,
        language: AppLanguage.english, returning: true, bottom: 24);
    expect(find.text(s.gymStartWorkout), findsOneWidget);
    expect(find.text(s.gymResume), findsNothing);
    expect(find.byType(EditableText), findsNothing);
    expect(find.text(s.practice), findsNWidgets(4));
    final router = container.read(appRouterProvider);
    for (final removed in [
      '/daily',
      '/daily/settings',
      '/daily/practice',
      '/history',
      '/storefront',
      '/category/id',
      '/quiz/id',
      '/quiz-library',
      '/home'
    ]) {
      expect(router.configuration.findMatch(removed).isError, isTrue,
          reason: removed);
    }
    await tap(tester, s.gymStartWorkout);
    fits(tester, bottom: 24);
    final id = run().attemptId;
    final key = run().puzzle.key;
    await enter(tester, '1234.50');
    expect(find.text('1,234.50'), findsOneWidget);
    await tester.tap(find.byTooltip(s.gymClose));
    await tester.pumpAndSettle();
    expect(find.text(s.gymResume), findsOneWidget);
    tester.platformDispatcher.localesTestValue = [const Locale('es', 'ES')];
    await tester.pumpAndSettle();
    await tap(tester, s.gymResume);
    expect(find.text('1.234,50'), findsOneWidget);
    expect((run().draft as EstimateDraft).entry, '1234.50');
    expect(run().puzzle.key, key);
    await tap(tester, s.gymCommit);
    final result = run().result!;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, s.gymResume);
    expect(run().attemptId, id);
    expect(run().result!.after, result.after);
    expect(find.text(s.gymNext), findsOneWidget);
    expect(await database.db.query('drill_attempts'), hasLength(1));
    await tester.tap(find.byTooltip(s.gymClose));
    await tester.pumpAndSettle();
    await tap(tester, s.gymProgress);
    expect(find.text(s.gymStations), findsOneWidget);
    await tap(tester, s.gymLibrary);
    expect(find.text(s.library), findsOneWidget);
    await tap(tester, s.settings);
    await tap(tester, s.gymSound);
    await tap(tester, s.gymHaptics);
    final feedback = await FeedbackSettings.read();
    expect(feedback.sound, isTrue);
    expect(feedback.haptics, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final reduced in [false, true]) {
    testWidgets(
        'Android route timing and system bars with reduced motion $reduced',
        (tester) async {
      final s = lookupAppLocalizations(const Locale('en'));
      await open(tester,
          language: AppLanguage.english,
          returning: true,
          reduced: reduced,
          settle: false);
      final maximum =
          reduced ? Duration.zero : const Duration(milliseconds: 300);
      void checkRoute(Finder finder) {
        final route = ModalRoute.of(tester.element(finder))!;
        expect(route.transitionDuration, lessThanOrEqualTo(maximum));
        expect(route.reverseTransitionDuration, lessThanOrEqualTo(maximum));
      }

      Future<void> checkInsets() async {
        final tab = find.ancestor(
            of: find.text(s.settings), matching: find.byType(InkWell));
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          for (final control in [tab, find.byType(DrillButton)]) {
            if (control.evaluate().isNotEmpty) {
              final bottom = tester.getBottomRight(control).dy;
              expect(bottom, lessThanOrEqualTo(640 - 48));
            }
          }
        }
        await tester.pumpAndSettle();
        expect(tab, findsOneWidget);
      }

      await checkInsets();
      checkRoute(find.text(s.gymStartWorkout));
      await tap(tester, s.gymStartWorkout);
      checkRoute(find.byType(NumberPad));
      await tester.tap(find.byTooltip(s.gymClose));
      await checkInsets();
      expect(find.text(s.gymResume), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('keypad keeps quick taps delivered in the same frame',
      (tester) async {
    await open(tester, language: AppLanguage.english, solo: Station.estimate);
    for (final digit in '115'.split('')) {
      await tester.tap(find.descendant(
          of: find.byType(NumberPad), matching: find.text(digit)));
    }
    await tester.pumpAndSettle();
    expect((run(Station.estimate).draft as EstimateDraft).entry, '115');
    await tester.tap(
        find.descendant(of: find.byType(NumberPad), matching: find.text('8')));
    final strings = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(strings.gymCommit));
    await tester.pumpAndSettle();
    final committed = run(Station.estimate);
    expect(committed.result, isNotNull);
    expect((committed.draft as EstimateDraft).entry, '1158');
    expect(find.text(strings.gymGuess('1,158')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'tenfold mark, tap to finish reveal and practice do not earn a streak',
      (tester) async {
    final s = lookupAppLocalizations(const Locale('en'));
    await open(tester, language: AppLanguage.english, returning: true);
    await tester.tap(find.byKey(const ValueKey(Station.estimate)));
    await tester.pumpAndSettle();
    final puzzle = run(Station.estimate).puzzle as Estimate;
    await enter(tester, (puzzle.exact * 10).toString());
    await tester.tap(find.text(s.gymCommit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text(s.gymFactor('10')), findsOneWidget);
    await tester.tapAt(const Offset(160, 240));
    await tester.pump();
    expect(
        tester
            .widgetList<Opacity>(find.byType(Opacity))
            .every((o) => o.opacity == 1),
        isTrue);
    await tap(tester, s.gymDone);
    expect(find.text(s.gymStartWorkout), findsOneWidget);
    expect(find.text(s.gymStreak(1)), findsNothing);
    expect(find.text(s.level(1)), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [1.0, 2.0]) {
    for (final station in Station.values) {
      testWidgets(
          'dense ${station.name} at 360 × 640, Spanish and ${size * 100}% text',
          (tester) async {
        await database.db.update('station_levels', {'level': 10, 'placing': 0});
        final s = lookupAppLocalizations(const Locale('es'));
        final seed = switch (station) {
          Station.claim => ClaimPuzzle.pool(10).indexOf(Claim.thirty),
          Station.rule => RulePuzzle.pool(10).indexOf(TripleRule.commonFactor),
          Station.estimate => List.generate(2000, (i) => i).firstWhere(
              (i) => Estimate.generate(10, i).kind == EstimateKind.growth),
          Station.hold => 3,
        };
        await open(tester,
            language: AppLanguage.spanish,
            textSize: size,
            reduced: true,
            solo: station,
            seed: seed);
        final controller = container.read(workoutProvider(station).notifier);
        Future<void> check() async {
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (size == 1) {
            fits(tester);
          } else {
            final scroll = find.byType(SingleChildScrollView);
            expect(scroll, findsOneWidget);
            final position = tester
                .state<ScrollableState>(find
                    .descendant(of: scroll, matching: find.byType(Scrollable))
                    .first)
                .position;
            position.jumpTo(position.maxScrollExtent);
            await tester.pumpAndSettle();
            expect(position.extentAfter, 0);
            expect(tester.takeException(), isNull);
            position.jumpTo(0);
            await tester.pumpAndSettle();
          }
        }

        await check();
        switch (station) {
          case Station.estimate:
            final numbers = GymNumbers(const Locale('es', 'MX'));
            final puzzle = run(station).puzzle as Estimate;
            final prompt = numbers.spoken(s, puzzle);
            expect(find.text(prompt), findsOneWidget);
            expect(prompt.allMatches(accessible(tester)), hasLength(1));
            await enter(tester, '999999999.99');
            await check();
            await tap(tester, s.gymCommit);
            expect(find.text(s.gymMissed), findsOneWidget);
          case Station.hold:
            final puzzle = run(station).puzzle as Hold;
            expect(puzzle.steps, hasLength(9));
            for (var i = 0; i <= 9; i++) {
              await tester.tapAt(const Offset(200, 160));
              await tester.pumpAndSettle();
            }
            await enter(tester, '0');
            await tap(tester, s.gymCommit);
            await check();
            final first = puzzle.steps.first;
            await tap(
                tester,
                s.gymHoldEquation('${puzzle.start}', first.operation.symbol,
                    '${first.operand}', '${puzzle.totals[1]}'));
            expect((run(station).draft as HoldDraft).slip, 0);
            expect(run(station).result?.passed, isFalse);
          case Station.claim:
            await enter(tester, '1000');
            await tap(tester, s.gymTry);
            expect(find.text(s.gymInvalid), findsOneWidget);
            expect((run(station).draft as ClaimDraft).tries, isEmpty);
            await tap(tester, s.gymClear);
            for (final n in [999, 998, 997, 996, 995, 994]) {
              await enter(tester, '$n');
              await check();
              await tap(tester, s.gymTry);
            }
            expect(find.text(s.gymClaimLimit), findsOneWidget);
            hidden(tester, s.proof(Claim.thirty));
            await tap(tester, s.gymAlways);
            expect(run(station).result?.passed, isTrue);
          case Station.rule:
            final puzzle = run(station).puzzle as RulePuzzle;
            final probes = <Triple>[];
            for (var i = 0; i < 8; i++) {
              final wheels = (16, 12, 20 + i * 2);
              controller.edit(RuleDraft(wheels, probes: [...probes]));
              await tester.pumpAndSettle();
              await tap(tester, s.gymTest);
              probes.add(wheels);
              expect(find.text(s.gymNudge),
                  i == 2 ? findsOneWidget : findsNothing);
              await check();
            }
            expect(find.text(s.gymTestLimit), findsOneWidget);
            await tap(tester, s.gymKnow);
            for (final t in puzzle.exam(probes)) {
              await check();
              hidden(tester, s.ruleText(puzzle.rule));
              await tap(
                  tester, puzzle.rule.accepts(t) ? s.gymFits : s.gymDoesNotFit);
            }
            expect(find.text(s.gymRuledOut), findsNothing);
        }
        await check();
        await tap(tester, s.gymDone);
        expect(find.text(s.gymStartWorkout), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
