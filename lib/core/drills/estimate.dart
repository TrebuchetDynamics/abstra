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
        final n = rng.between(5, level == 5 ? 18 : 79) * 10 +
            rng.pick<int>([1, 2, 3, 4, 6, 7, 8, 9]);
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

  static int _near(num value, int step) => (value / step).round() * step;

  /// Try the easiest mental factors first. Keep a finer digit if the two
  /// rounding errors would push this shortcut outside the pass zone.
  ({int left, int right}) get roundedProduct {
    for (final step in [100, 50, 25, 10, 5, 1]) {
      final left = _near(a, step);
      final right = _near(b, math.min(step, 10));
      if (passes(left * right)) return (left: left, right: right);
    }
    return (left: a, right: b);
  }

  // Working backwards avoids a second long division in the reveal.
  int get _nearQuotient {
    for (final step in [1000, 500, 100, 50, 10]) {
      final guess = _near(exact, step);
      if (passes(guess)) return guess;
    }
    return exact.toInt();
  }

  /// Divide first. a / c is at least 31 / 11, so rounding to the nearest
  /// half is always within 9%. Prefer a whole number when it works.
  ({num factor, int other}) get roundedRatio {
    for (final precision in [1, 2]) {
      final factor = (a * precision / c).round() / precision;
      if (!passes(factor * b)) continue;
      for (final step in [100, 50, 10, 5]) {
        final other = _near(b, step);
        if ((b - other).abs() <= b * 0.1 && passes(factor * other)) {
          return (factor: factor, other: other);
        }
      }
      return (factor: factor, other: b);
    }
    throw StateError('Ratio outside the generated range');
  }

  /// The rule of 72 estimates years per doubling. Use simple interest for
  /// the few years left over. The entire supported rate/year grid is tested.
  ({int period, int multiple, int yearsLeft}) get growthSteps {
    final period = (72 / b).round();
    return (
      period: period,
      multiple: 1 << (c ~/ period),
      yearsLeft: c % period
    );
  }

  int get _roughGrowth {
    final steps = growthSteps;
    return a * steps.multiple * (100 + b * steps.yearsLeft) ~/ 100;
  }

  num get shortcut => switch (kind) {
        EstimateKind.product => roundedProduct.left * roundedProduct.right,
        EstimateKind.quotient => _nearQuotient,
        EstimateKind.ratio => roundedRatio.factor * roundedRatio.other,
        // A nearby square bounds the root.
        EstimateKind.root =>
          (exact / (exact < 100 ? 5 : 10)).round() * (exact < 100 ? 5 : 10),
        EstimateKind.power => (1 << (a % 10)) * math.pow(1000, a ~/ 10),
        EstimateKind.growth => _roughGrowth,
      };
}
