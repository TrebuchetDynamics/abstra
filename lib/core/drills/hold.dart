import 'station.dart';

enum Operation {
  add('+'),
  subtract('−'),
  multiply('×'),
  divide('÷');

  const Operation(this.symbol);
  final String symbol;
}

class HoldStep {
  const HoldStep(this.operation, this.operand);
  final Operation operation;
  final int operand;

  int apply(int current) => switch (operation) {
        Operation.add => current + operand,
        Operation.subtract => current - operand,
        Operation.multiply => current * operand,
        Operation.divide => current ~/ operand,
      };
}

class Hold implements Puzzle {
  const Hold._(this.start, this.steps);
  final int start;
  final List<HoldStep> steps;

  @override
  Station get station => Station.hold;
  @override
  String get key =>
      '$start:${steps.map((s) => '${s.operation.symbol}${s.operand}').join()}';

  static int stepCount(int level) => 4 + level ~/ 2;

  factory Hold.generate(int level, int seed) {
    final rng = DrillRandom(seed);
    final start = rng.between(8, 12 + 7 * level);
    final count = stepCount(level);
    final steps = <HoldStep>[];
    final seen = {start};
    var current = start;
    for (var i = 0; i < count; i++) {
      final size = 6 + level * level;
      final options = <HoldStep>[];
      for (var d = 2; d <= 2 + (level + 1) ~/ 2; d++) {
        if (current % d == 0 && current > d) {
          options.add(HoldStep(Operation.divide, d));
        }
        if (current * d <= 70 + 50 * level) {
          options.add(HoldStep(Operation.multiply, d));
        }
      }
      for (var d = 2; d <= size; d++) {
        if (d < current) options.add(HoldStep(Operation.subtract, d));
        if (current + d <= 100 + level * 70) {
          options.add(HoldStep(Operation.add, d));
        }
      }
      options.removeWhere((step) => seen.contains(step.apply(current)));
      final varied = options
          .where((step) => step.operation != steps.lastOrNull?.operation)
          .toList();
      final pool = varied.isEmpty ? options : varied;
      final op = rng.pick(pool.map((s) => s.operation).toSet().toList());
      final step = rng.pick(pool.where((s) => s.operation == op).toList());
      steps.add(step);
      current = step.apply(current);
      seen.add(current);
    }
    return Hold._(start, List.unmodifiable(steps));
  }

  List<int> get totals {
    final values = [start];
    for (final step in steps) {
      values.add(step.apply(values.last));
    }
    return values;
  }

  bool passes(int guess) => guess == totals.last;
}
