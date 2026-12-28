import 'station.dart';

typedef Triple = (int, int, int);

extension TripleValues on Triple {
  List<int> get values => [$1, $2, $3];
  Triple replace(int index, int number) => switch (index) {
        0 => (number, $2, $3),
        1 => ($1, number, $3),
        _ => ($1, $2, number),
      };
}

enum SimpleIdea {
  equalSteps,
  increasing,
  allEven,
  outsideEqual,
  firstTwoEqual,
  middleEven,
  lastLargest,
  multipleOfThree;

  bool accepts(Triple t) {
    final (a, b, c) = t;
    return switch (this) {
      equalSteps => b - a == c - b,
      increasing => a < b && b < c,
      allEven => a.isEven && b.isEven && c.isEven,
      outsideEqual => a == c,
      firstTwoEqual => a == b,
      middleEven => b.isEven,
      lastLargest => c > a && c > b,
      multipleOfThree => a % 3 == 0 && b % 3 == 0 && c % 3 == 0,
    };
  }
}

enum TripleRule {
  increasing(SimpleIdea.equalSteps),
  allEven(SimpleIdea.increasing),
  lastLargest(SimpleIdea.increasing),
  different(SimpleIdea.increasing),
  middleLargest(SimpleIdea.outsideEqual),
  nearEnds(SimpleIdea.outsideEqual),
  evenSum(SimpleIdea.allEven),
  repetition(SimpleIdea.firstTwoEqual),
  oneEven(SimpleIdea.middleEven),
  average(SimpleIdea.increasing),
  sum(SimpleIdea.lastLargest),
  triangle(SimpleIdea.increasing),
  multipleOfThree(SimpleIdea.multipleOfThree),
  commonFactor(SimpleIdea.allEven);

  const TripleRule(this.idea);
  final SimpleIdea idea;

  bool accepts(Triple triple) {
    final (a, b, c) = triple;
    return switch (this) {
      increasing => a < b && b < c,
      allEven => a.isEven && b.isEven && c.isEven,
      lastLargest => c > a && c > b,
      different => a != b && b != c && a != c,
      middleLargest => b > a && b > c,
      nearEnds => (a - c).abs() <= 5,
      evenSum => (a + b + c).isEven,
      repetition => a == b || b == c || a == c,
      oneEven => (a % 2 + b % 2 + c % 2) == 2,
      average => 2 * b == a + c,
      sum => a + b == c,
      triangle => a + b > c && b + c > a && a + c > b,
      multipleOfThree => (a + b + c) % 3 == 0,
      commonFactor => a.gcd(b).gcd(c) > 1 || (a == 0 && b == 0 && c == 0),
    };
  }

  bool distinguishes(Triple t) => accepts(t) != idea.accepts(t);

  /// Deliberate boundary cases keep the final test from being six easy
  /// guesses. A near miss often satisfies the example's simpler pattern.
  Triple candidate(DrillRandom rng, bool fits) {
    final x = rng.between(2, 12);
    final y = rng.between(1, 7);
    final z = rng.between(1, 6);
    final a = x * 2;
    final b = y * 2;
    final c = z * 2;
    return switch (this) {
      increasing => fits
          ? (x, x + y, x + y + z + 1)
          : rng.pick([(x, x, x + y), (x + y + z, x + y, x), (x, x + y, x + y)]),
      allEven => fits ? (a, b, c) : (a, b + 1, c),
      lastLargest => fits ? (x + y, x, x + y + z) : (x + y, x, x + y),
      different => fits ? (x + y, x + y + z, x) : (x, x + y, x),
      middleLargest => fits ? (x, x + y + z, x + y) : (x, x + y, x + y),
      nearEnds =>
        fits ? (x, z, x + rng.between(1, 5)) : (x, y, x + rng.between(6, 9)),
      evenSum => fits ? (a + 1, b + 1, c) : (a, b, c + 1),
      repetition => fits ? (x + y, x, x) : (x, x + y, x + y + z),
      oneEven => fits ? (a, b + 1, c + 1) : (a, b, c + 1),
      average => fits ? (x + b, x + y, x) : (x, x + y, x + b + 1),
      sum => fits ? (x, y, x + y) : (x, y, x + y + 1),
      triangle => fits ? (x + y, x + z, y + z) : (x, y, x + y),
      multipleOfThree =>
        fits ? (3 * x + 1, 3 * y + 2, 3 * z) : (3 * x, 3 * y, 3 * z + 1),
      commonFactor => fits ? (3 * x, 3 * y, 3 * z) : (a, a + 1, c),
    };
  }
}

class RulePuzzle implements Puzzle {
  RulePuzzle._(this.rule, this.seed);
  final TripleRule rule;
  final int seed;
  @override
  Station get station => Station.rule;
  @override
  String get key => rule.name;
  // The same rule shouldn't be recognizable by its starting numbers.
  // Every example also supports a tempting alternative the player can test.
  static final _examples = {
    for (final rule in TripleRule.values)
      rule: [
        for (var a = 1; a <= 12; a++)
          for (var b = 1; b <= 12; b++)
            for (var c = 1; c <= 12; c++)
              if ((a != b || b != c) &&
                  rule.accepts((a, b, c)) &&
                  rule.idea.accepts((a, b, c)))
                (a, b, c),
      ],
  };

  late final Triple example = DrillRandom(seed).pick(_examples[rule]!);

  static List<TripleRule> pool(int level) {
    final center = ((level - 1) * (TripleRule.values.length - 1) / 9).round();
    return TripleRule.values
        .where((r) => (r.index - center).abs() <= 1)
        .toList();
  }

  factory RulePuzzle.generate(int level, int seed) {
    final choices = pool(level);
    return RulePuzzle._(choices[seed % choices.length], seed);
  }

  List<Triple> exam(List<Triple> tested) {
    final rng = DrillRandom(seed);
    final used = {...tested, example};
    final result = <Triple>[];
    for (final fits in [true, false]) {
      for (var i = 0; i < 3; i++) {
        Triple t;
        var tries = 0;
        do {
          // Mix constructed vs unstructured cases so a position or
          // surface pattern cannot reliably predict the verdict.
          t = i == 0 || tries++ > 25
              ? rule.candidate(rng, fits)
              : (rng.between(0, 20), rng.between(0, 20), rng.between(0, 20));
          if (rng.next(2) == 0) t = (t.$3, t.$2, t.$1);
        } while (rule.accepts(t) != fits || !used.add(t));
        result.add(t);
      }
    }
    rng.shuffle(result);
    return result;
  }

  int score(List<Triple> tested, List<bool> answers) {
    final questions = exam(tested);
    return answers.indexed
        .where((entry) => rule.accepts(questions[entry.$1]) == entry.$2)
        .length;
  }
}
