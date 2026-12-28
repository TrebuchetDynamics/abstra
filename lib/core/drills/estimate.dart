import 'dart:math' as math;

import 'station.dart';

enum EstimateKind { product, root, quotient, ratio, power, growth }

/// a × b, √a, a ÷ b, a × b ÷ c, 2^a, or a growing by b% for c periods.
/// The operands are chosen so even the exact result fits on the reveal.
class Estimate implements Puzzle {
  const Estimate._(
      this.kind, this.a, this.b, this.c, this.exact, this.tolerance);

  final EstimateKind kind;
  final int a;
  final int b;
  final int c;
  final num exact;
  final int tolerance;

  @override
  Station get station => Station.estimate;
  @override
  String get key => '${kind.name}:$a:$b:$c';

  factory Estimate.generate(int level, int seed) {
    final rng = DrillRandom(seed);
    if (level <= 4) {
      final high = [0, 49, 99, 499, 999][level];
      final a =
          rng.between(level < 3 ? 1 : 10, high ~/ 10) * 10 + rng.between(1, 9);
      final b = rng.between(level.isEven ? 3 : 1, level == 1 ? 4 : 9) * 10 +
          rng.between(1, 9);
      return Estimate._(EstimateKind.product, a, b, 1, a * b, 10);
    }
    if (level <= 6) {
      if (rng.next(2) == 0) {
        final n = rng.between(5, level == 5 ? 18 : 79) * 10 + rng.between(1, 9);
        return Estimate._(EstimateKind.root, n * n, 1, 1, n, 5);
      }
      final b = rng.between(level == 5 ? 12 : 41, 97);
      final q = rng.between((10000 / b).ceil(), 99999 ~/ b);
      return Estimate._(EstimateKind.quotient, b * q, b, 1, q, 10);
    }
    if (level <= 8) {
      // Distribute the divisor's factors across both operands.
      final x = rng.between(3, 9);
      final y = rng.between(4, 11);
      final p = rng.between(31, 99);
      final q = rng.between(12, level == 7 ? 28 : 91);
      return Estimate._(EstimateKind.ratio, x * p, y * q, x * y, p * q, 15);
    }
    if (rng.next(2) == 0) {
      final exponent = rng.between(level == 9 ? 15 : 20, level == 9 ? 25 : 30);
      return Estimate._(EstimateKind.power, exponent, 1, 1, 1 << exponent, 15);
    }
    final principal = rng.between(2, 49) * 100;
    final rate = rng.pick([5, 10, 15, 20, 25]);
    final years = rng.between(3, level == 9 ? 4 : 6);
    final amount =
        principal * math.pow(100 + rate, years) / math.pow(100, years);
    return Estimate._(EstimateKind.growth, principal, rate, years, amount, 25);
  }

  double percentOff(num guess) => (guess - exact).abs() * 100 / exact;
  bool passes(num guess) => percentOff(guess) <= tolerance + 1e-10;
  double? factor(num guess) {
    if (guess <= 0) return null;
    final ratio = math.max(exact / guess, guess / exact);
    return ratio >= 10 - 1e-10 ? ratio : null;
  }

  /// For multiplication and division prefer coarse mental arithmetic.
  /// Keep a finer digit if rounding both values would miss the target.
  ({int left, int right, int divisor, num result}) get rounded {
    int near(int n, int unit) => (n / unit).round() * unit;
    for (final step in [100, 50, 25, 10, 5, 1]) {
      final left = near(a, a >= 1000 ? step * 10 : step);
      final right = near(b, math.min(step, b < 100 ? 10 : 100));
      final divisor = c == 1 ? 1 : near(c, math.min(step, 10));
      final result =
          kind == EstimateKind.quotient ? left / right : left * right / divisor;
      if (passes(result)) {
        return (left: left, right: right, divisor: divisor, result: result);
      }
    }
    return (left: a, right: b, divisor: c, result: exact);
  }

  num get shortcut => switch (kind) {
        EstimateKind.product ||
        EstimateKind.quotient ||
        EstimateKind.ratio =>
          rounded.result,
        // A nearby square bounds the root.
        EstimateKind.root =>
          (exact / (exact < 100 ? 5 : 10)).round() * (exact < 100 ? 5 : 10),
        EstimateKind.power => (1 << (a % 10)) * math.pow(1000, a ~/ 10),
        // First two terms of growth beyond the principal.
        EstimateKind.growth =>
          a * (1 + c * b / 100 + c * (c - 1) * b * b / 20000),
      };
}
