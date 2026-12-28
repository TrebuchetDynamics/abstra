import 'dart:math' as math;

import 'package:ergo/core/drills/claim.dart';
import 'package:ergo/core/drills/estimate.dart';
import 'package:ergo/core/drills/hold.dart';
import 'package:ergo/core/drills/rule.dart';
import 'package:ergo/core/drills/station.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('placement ends on first miss, with floors, ceilings and pass reset',
      () {
    var level = const StationLevel();
    final levels = [level.level];
    for (final pass in [
      true,
      true,
      true,
      true,
      true,
      false,
      true,
      false,
      true,
      true
    ]) {
      level = level.after(pass);
      levels.add(level.level);
    }
    expect(levels, [2, 4, 6, 8, 10, 10, 9, 9, 8, 8, 9]);
    expect(level.placing, isFalse);
    expect(level.after(true).after(true).after(true).after(true).level, 10);
    level = const StationLevel().after(false).after(false);
    expect(level.level, 1);
    expect(level.after(true).level, 1);
    expect(level.after(true).after(true).level, 2);
    expect(workoutOrder, [
      Station.estimate,
      Station.hold,
      Station.estimate,
      Station.claim,
      Station.hold,
      Station.estimate,
      Station.rule
    ]);
  });

  for (var level = 1; level <= 10; level++) {
    test('level $level · 2,000 seeds per station', () {
      final kinds = <EstimateKind>{};
      final growth = <(int, int)>{};
      final examples = <TripleRule, Set<Triple>>{};
      final claims = <Claim>{};
      for (var seed = 0; seed < 2000; seed++) {
        final estimate = Estimate.generate(level, seed);
        kinds.add(estimate.kind);
        if (estimate.kind == EstimateKind.growth) {
          growth.add((estimate.b, estimate.c));
        }
        _estimate(estimate, level, seed);
        _hold(Hold.generate(level, seed), level, seed);
        final rule = RulePuzzle.generate(level, seed);
        _rule(rule, level, seed);
        (examples[rule.rule] ??= {}).add(rule.example);
        final puzzle = ClaimPuzzle.generate(level, seed);
        final claim = puzzle.claim;
        claims.add(claim);
        final input = claim.counterexample ?? claim.minimum;
        if ((level - claim.level).abs() > 1 ||
            claim.test(input)?.holds != (claim.counterexample == null) ||
            ClaimPuzzle.generate(level, seed).key != puzzle.key) {
          fail('Claim $level/$seed: $claim');
        }
      }
      expect(
          kinds,
          unorderedEquals(switch (level) {
            <= 4 => [EstimateKind.product],
            <= 6 => [EstimateKind.root, EstimateKind.quotient],
            <= 8 => [EstimateKind.ratio],
            _ => [EstimateKind.power, EstimateKind.growth],
          }));
      expect(examples.keys, unorderedEquals(RulePuzzle.pool(level)));
      if (level >= 9) {
        expect(
            growth,
            unorderedEquals([
              for (final rate in [5, 10, 15, 20, 25])
                for (var years = 3; years <= (level == 9 ? 4 : 6); years++)
                  (rate, years),
            ]));
      }
      for (final group in examples.values) {
        expect(group.length, greaterThanOrEqualTo(12));
      }
      expect(claims, unorderedEquals(ClaimPuzzle.pool(level)));
    });
  }

  test(
      'every stated counterexample works, and every theorem holds across its domain',
      () {
    const counterexamples = {
      Claim.squareGreater: [0, 1],
      Claim.digitDouble: [5],
      Claim.factorial: [4],
      Claim.digitSeven: [16],
      Claim.elevenPrime: [11],
      Claim.twelve: [6],
      Claim.threeSquares: [7],
      Claim.sixNeighbors: [20],
      Claim.mersenne: [11],
      Claim.primeDifference: [7],
      Claim.fortyOne: [40],
      Claim.ones: [10],
      Claim.tripleLarger: [3],
      Claim.sameDigit: [2],
      Claim.evenDigitSum: [11],
      Claim.doublePrime: [4],
      Claim.evenPlusOne: [8],
      Claim.oddPlusTwo: [5],
      Claim.sixApart: [3],
      Claim.nextPrime: [23],
      Claim.twentyFive: [7],
      Claim.reverseSquare: [14],
    };
    expect(Claim.values, hasLength(40));
    expect(Claim.values.where((c) => c.counterexample != null),
        unorderedEquals(counterexamples.keys));
    for (final claim in Claim.values) {
      expect(claim.test(claim.minimum - 1), isNull);
      expect(claim.test(claim.maximum + 1), isNull);
      for (final n in counterexamples[claim] ?? const <int>[]) {
        expect(claim.test(n)?.holds, isFalse, reason: '$claim at $n');
      }
      var valid = 0;
      for (var n = claim.minimum; n <= claim.maximum; n++) {
        final check = claim.test(n);
        final inDomain = switch (claim.domain) {
          ClaimDomain.even => n.isEven,
          ClaimDomain.odd => n.isOdd,
          ClaimDomain.prime =>
            n >= 2 && ![for (var i = 2; i * i <= n; i++) n % i].contains(0),
          ClaimDomain.whole => true,
        };
        if ((check != null) != inDomain) fail('$claim: invalid domain at $n');
        if (check == null) continue;
        valid++;
        if (check.math.isEmpty ||
            (claim.counterexample == null && !check.holds)) {
          fail('$claim: $n');
        }
      }
      expect(valid, greaterThanOrEqualTo(6));
    }
  });

  test('all 14 rules can appear and have one consistent verdict per triple',
      () {
    expect(
        {for (var level = 1; level <= 10; level++) ...RulePuzzle.pool(level)},
        unorderedEquals(TripleRule.values));
    for (final rule in TripleRule.values) {
      expect([
        for (var a = 0; a < 10; a++)
          for (var b = 0; b < 10; b++)
            for (var c = 0; c < 10; c++) rule.distinguishes((a, b, c))
      ], contains(true));
    }
    expect(TripleRule.commonFactor.accepts((0, 0, 0)), isTrue);
    expect(TripleRule.triangle.accepts((1, 2, 3)), isFalse);
    expect(TripleRule.nearEnds.accepts((1, 9, 6)), isTrue);
    expect(TripleRule.nearEnds.accepts((1, 9, 7)), isFalse);
  });
}

void _estimate(Estimate e, int level, int seed) {
  final a = e.a;
  final b = e.b;
  final c = e.c;
  final (answer, tolerance, valid) = switch (e.kind) {
    EstimateKind.product => (
        a * b,
        10,
        a.toString().length == (level <= 2 ? 2 : 3) && b >= 10 && b < 100
      ),
    EstimateKind.root => (math.sqrt(a), 5, a > 0),
    EstimateKind.quotient => (
        a / b,
        10,
        a >= 10000 && a < 100000 && b >= 10 && b < 100
      ),
    EstimateKind.ratio => (a * b / c, 15, a > 0 && b > 0 && c > 0),
    EstimateKind.power => (math.pow(2, a), 15, a >= 15 && a <= 30),
    EstimateKind.growth => (a * math.pow(1 + b / 100, c), 25, b > 0 && c > 1),
  };
  if (!valid ||
      e.tolerance != tolerance ||
      (e.exact - answer).abs() > 0.000001 ||
      !e.passes(e.shortcut) ||
      !e.passes(answer) ||
      !e.passes(answer * (1 + tolerance / 100)) ||
      !e.passes(answer * (1 - tolerance / 100)) ||
      e.passes(answer * (1 + (tolerance + 0.01) / 100)) ||
      e.passes(0) ||
      e.factor(0) != null ||
      e.factor(answer * 9) != null ||
      e.factor(answer / 10) == null ||
      e.factor(answer * 20) == null ||
      Estimate.generate(level, seed).key != e.key) {
    fail('Estimate $level/$seed: ${e.key} = $answer shortcut ${e.shortcut}');
  }
}

void _hold(Hold h, int level, int seed) {
  var total = h.start;
  final totals = {total};
  for (final step in h.steps) {
    final n = step.operand;
    if (n <= 0 || (step.operation == Operation.divide && total % n != 0)) {
      fail('Hold $level/$seed: ${h.key}');
    }
    total = switch (step.operation) {
      Operation.add => total + n,
      Operation.subtract => total - n,
      Operation.multiply => total * n,
      Operation.divide => total ~/ n,
    };
    if (total < 1 || !totals.add(total)) fail('Hold $level/$seed: ${h.key}');
  }
  if (h.steps.length != 4 + level ~/ 2 ||
      !h.passes(total) ||
      h.passes(total + 1) ||
      Hold.generate(level, seed).key != h.key) {
    fail('Hold $level/$seed: ${h.key}');
  }
}

void _rule(RulePuzzle puzzle, int level, int seed) {
  final rule = puzzle.rule;
  final probes = [...puzzle.exam([]), (0, 0, 0), (99, 99, 99)];
  final six = puzzle.exam(probes);
  final replay = RulePuzzle.generate(level, seed);
  final again = replay.exam(probes);
  final truth = six.map(rule.accepts).toList();
  if (!rule.accepts(puzzle.example) ||
      !rule.idea.accepts(puzzle.example) ||
      puzzle.example != replay.example ||
      six.length != 6 ||
      six.toSet().length != 6 ||
      six.any((t) =>
          t == puzzle.example ||
          probes.contains(t) ||
          t.values.any((n) => n < 0 || n > 99)) ||
      truth.where((t) => t).length != 3 ||
      puzzle.score(probes, truth) != 6 ||
      puzzle.score(probes, [!truth.first, ...truth.skip(1)]) != 5 ||
      !six.indexed.every((pair) => pair.$2 == again[pair.$1])) {
    fail('Rule $level/$seed: $rule $six');
  }
}
