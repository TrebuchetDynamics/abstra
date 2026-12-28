enum Station { estimate, hold, claim, rule }

const workoutOrder = [
  Station.estimate,
  Station.hold,
  Station.estimate,
  Station.claim,
  Station.hold,
  Station.estimate,
  Station.rule,
];

class StationLevel {
  const StationLevel(
      {this.level = 2, this.placing = true, this.onePass = false})
      : assert(level >= 1 && level <= 10);

  final int level;
  final bool placing;
  final bool onePass;

  StationLevel after(bool pass) {
    if (!pass) {
      return StationLevel(level: (level - 1).clamp(1, 10), placing: false);
    }
    if (placing) return StationLevel(level: (level + 2).clamp(1, 10));
    return StationLevel(
      level: onePass ? (level + 1).clamp(1, 10) : level,
      placing: false,
      onePass: !onePass,
    );
  }
}

abstract interface class Puzzle {
  Station get station;
  String get key;
}

/// The Park–Miller sequence keeps saved seeds reproducible across SDK updates.
class DrillRandom {
  DrillRandom(int seed) : _state = seed % 2147483646 + 1 {
    // Mix neighboring seeds before selecting the first operand.
    next(2);
  }

  int _state;

  int next(int limit) {
    _state = _state * 48271 % 2147483647;
    return _state % limit;
  }

  int between(int low, int high) => low + next(high - low + 1);
  T pick<T>(List<T> choices) => choices[next(choices.length)];

  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = next(i + 1);
      final old = items[i];
      items[i] = items[j];
      items[j] = old;
    }
  }
}
