import 'package:ergo/core/drills/estimate.dart';
import 'package:ergo/core/drills/round.dart';
import 'package:ergo/core/drills/station.dart';
import 'package:ergo/core/drills/workout.dart';
import 'package:ergo/core/ui/gym_theme.dart';
import 'package:ergo/features/gym/drill_copy.dart';
import 'package:ergo/features/gym/feedback.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'one decimal key and regional grouping preserve each digit while editing',
      () {
    final mx = GymNumbers(const Locale('es', 'MX'));
    final es = GymNumbers(const Locale('es', 'ES'));
    final us = GymNumbers(const Locale('en', 'US'));
    expect(mx.decimal, '.');
    expect(es.decimal, ',');
    for (final entry in {
      '1234.50': '1,234.50',
      '0.': '0.',
      '1234567': '1,234,567',
      '12.00': '12.00'
    }.entries) {
      expect(mx.typing(entry.key), entry.value);
      expect(us.typing(entry.key), entry.value);
    }
    expect(es.typing('1234.50'), '1.234,50');
    expect(es.percent(0.002), '<0,1');
    expect(mx.percent(10), '10');
    expect(mx.percent(10.01, missedLimit: 10), '>10');
    expect(es.value(1234567.8901), '1.234.567,8901');
    expect(mx.value(1234567.8901), '1,234,567.8901');
    String add(String current, String key) =>
        inputDigit(current, key, maxDigits: 4);
    expect(add('', '.'), '0.');
    expect(add('0', '5'), '5');
    expect(add('1.', '.'), '1.');
    expect(add('1234', '5'), '1234');
    expect(add('1234', '.'), '1234.');
    expect(add('1234.50', ''), '1234.5');
    expect(add('0.888888', '8'), '0.888888');
  });

  test('each shortcut uses the numbers on this puzzle in each region', () {
    for (final region in [
      const Locale('en', 'US'),
      const Locale('es', 'MX'),
      const Locale('es', 'ES')
    ]) {
      final s = lookupAppLocalizations(region);
      final numbers = GymNumbers(region);
      final kinds = <EstimateKind>{};
      for (var level = 1; level <= 10; level++) {
        for (var seed = 0; seed < 32; seed++) {
          final puzzle = Estimate.generate(level, seed);
          kinds.add(puzzle.kind);
          expect(numbers.expression(puzzle), isNotEmpty);
          expect(numbers.spoken(s, puzzle), isNotEmpty);
          final tip = numbers.tip(s, puzzle);
          expect(
              tip,
              anyOf(contains(numbers.value(puzzle.shortcut, 2)),
                  contains(numbers.value(puzzle.a))));
          expect(tip, isNot(contains('Infinity')));
          expect(tip, isNot(contains('NaN')));
        }
      }
      expect(kinds, unorderedEquals(EstimateKind.values));
    }
  });

  test('station labels and key feedback meet the 4.5 to 1 contrast threshold',
      () {
    for (final (fg, bg) in [
      for (final s in Station.values) (s.foreground, s.color),
      (GymColors.ink, GymColors.yellow),
      (Colors.white, GymColors.night),
      for (final brightness in Brightness.values)
        (
          gymTheme(brightness).colorScheme.onSurfaceVariant,
          gymTheme(brightness).colorScheme.surfaceContainerHighest
        ),
    ]) {
      final a = fg.computeLuminance(), b = bg.computeLuminance();
      final ratio =
          (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
  });

  test(
      'short haptics can be disabled, sound is opt-in and only plays one result cue',
      () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await FeedbackSettings.read();
    expect(settings.haptics, isTrue);
    expect(settings.sound, isFalse);
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final audio = MockAudioService();
    when(audio.playCorrect).thenAnswer((_) async {});
    when(audio.playIncorrect).thenAnswer((_) async {});
    when(audio.playLevelUp).thenAnswer((_) async {});
    final controller = FeedbackController(settings, () => audio);
    addTearDown(controller.dispose);
    void sequence() {
      controller.key();
      controller.commit();
      controller.result(
          const RoundResult(Station.rule, true, 5, 5, null, playedLevel: 5));
      controller.result(
          const RoundResult(Station.rule, false, 5, 4, null, playedLevel: 5));
      controller.result(
          const RoundResult(Station.rule, true, 4, 5, null, playedLevel: 4));
    }

    sequence();
    verifyZeroInteractions(audio);
    expect(calls.map((c) => c.method), everyElement('HapticFeedback.vibrate'));
    expect(calls.map((c) => c.arguments).toSet(), hasLength(4));
    calls.clear();
    await controller.set(haptics: false);
    await controller.set(sound: true);
    sequence();
    expect(calls, isEmpty);
    verify(audio.playCorrect).called(1);
    verify(audio.playIncorrect).called(1);
    verify(audio.playLevelUp).called(1);
    verifyNoMoreInteractions(audio);
    final restored = await FeedbackSettings.read();
    expect(restored.haptics, isFalse);
    expect(restored.sound, isTrue);
  });
}
