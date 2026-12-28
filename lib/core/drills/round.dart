import 'dart:convert';

import 'claim.dart';
import 'estimate.dart';
import 'hold.dart';
import 'rule.dart';
import 'station.dart';

Puzzle generatePuzzle(Station station, int level, int seed) =>
    switch (station) {
      Station.estimate => Estimate.generate(level, seed),
      Station.hold => Hold.generate(level, seed),
      Station.claim => ClaimPuzzle.generate(level, seed),
      Station.rule => RulePuzzle.generate(level, seed),
    };

/// Drafts use plain digits and a canonical decimal point. Only presentation
/// depends on the region. Persist a step index, never a Hold running total.
sealed class DrillDraft {
  const DrillDraft();
  Map<String, Object?> toJson();

  /// Null means the player hasn't supplied a complete answer yet.
  bool? grade(Puzzle puzzle);

  static DrillDraft read(Puzzle puzzle, String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    final entry = data['entry'] as String? ?? '';
    Triple triple(List<dynamic> v) => (v[0] as int, v[1] as int, v[2] as int);
    return switch (puzzle.station) {
      Station.estimate => EstimateDraft(entry),
      Station.hold =>
        HoldDraft(data['step'] as int? ?? 0, entry, data['slip'] as int?),
      Station.claim => ClaimDraft(
          entry: entry,
          tries: (data['tries'] as List? ?? []).cast<int>(),
          decision: data['decision'] == null
              ? null
              : ClaimDecision.values.byName(data['decision'] as String),
        ),
      Station.rule => RuleDraft(
          data['wheels'] == null
              ? (puzzle as RulePuzzle).example
              : triple(data['wheels'] as List),
          editing: data['editing'] as int?,
          entry: entry,
          probes:
              (data['probes'] as List? ?? []).cast<List>().map(triple).toList(),
          classifying: data['classifying'] as bool? ?? false,
          answers: (data['answers'] as List? ?? []).cast<bool>(),
        ),
    };
  }
}

class EstimateDraft extends DrillDraft {
  const EstimateDraft(this.entry);
  final String entry;
  @override
  Map<String, Object?> toJson() => {'entry': entry};
  @override
  bool? grade(covariant Estimate puzzle) =>
      entry.isEmpty ? null : puzzle.passes(num.parse(entry));
}

class HoldDraft extends DrillDraft {
  const HoldDraft(this.step, [this.entry = '', this.slip]);
  final int step;
  final String entry;
  final int? slip;
  bool asking(Hold puzzle) => step > puzzle.steps.length;

  @override
  Map<String, Object?> toJson() =>
      {'step': step, 'entry': entry, if (slip != null) 'slip': slip};
  @override
  bool? grade(covariant Hold puzzle) =>
      !asking(puzzle) || entry.isEmpty ? null : puzzle.passes(int.parse(entry));
}

enum ClaimDecision { always, stuck }

enum InputIssue { outOfRange, duplicate }

class ClaimDraft extends DrillDraft {
  const ClaimDraft({this.entry = '', this.tries = const [], this.decision});
  final String entry;
  final List<int> tries;
  final ClaimDecision? decision;
  static const limit = 6;

  InputIssue? issue(Claim claim) {
    final n = int.tryParse(entry);
    if (n == null || !claim.inDomain(n)) return InputIssue.outOfRange;
    if (tries.contains(n)) return InputIssue.duplicate;
    return null;
  }

  ClaimDraft probe(Claim claim) => issue(claim) != null || tries.length >= limit
      ? this
      : ClaimDraft(tries: [...tries, int.parse(entry)]);

  @override
  Map<String, Object?> toJson() => {
        'entry': entry,
        'tries': tries,
        if (decision != null) 'decision': decision!.name
      };

  bool broke(Claim claim) =>
      tries.isNotEmpty && claim.test(tries.last)?.holds == false;
  @override
  bool? grade(covariant ClaimPuzzle puzzle) {
    if (broke(puzzle.claim)) return true;
    // Using the last probe is not a verdict. A true claim can still pass.
    return switch (decision) {
      ClaimDecision.always => puzzle.claim.counterexample == null,
      ClaimDecision.stuck => false,
      null => null,
    };
  }
}

class RuleDraft extends DrillDraft {
  const RuleDraft(this.wheels,
      {this.editing,
      this.entry = '',
      this.probes = const [],
      this.classifying = false,
      this.answers = const []});
  final Triple wheels;
  final int? editing;
  final String entry;
  final List<Triple> probes;
  final bool classifying;
  final List<bool> answers;
  static const limit = 8;
  static const examSize = 6;

  bool nudge(TripleRule rule) =>
      probes.length == 3 && probes.every(rule.accepts);
  RuleDraft turn(int index, int value) =>
      RuleDraft(wheels.replace(index, value), probes: probes);
  RuleDraft edit(int index, [String value = '']) =>
      RuleDraft(wheels, probes: probes, editing: index, entry: value);
  RuleDraft finishEdit() => editing == null || entry.isEmpty
      ? RuleDraft(wheels, probes: probes)
      : turn(editing!, int.parse(entry));
  RuleDraft test() => probes.length >= limit || probes.contains(wheels)
      ? this
      : RuleDraft(wheels, probes: [...probes, wheels]);
  RuleDraft classify() => RuleDraft(wheels, probes: probes, classifying: true);
  RuleDraft answer(bool fits) => !classifying || answers.length >= examSize
      ? this
      : RuleDraft(wheels,
          probes: probes, classifying: true, answers: [...answers, fits]);

  @override
  Map<String, Object?> toJson() => {
        'wheels': wheels.values,
        if (editing != null) 'editing': editing,
        'entry': entry,
        'probes': [for (final probe in probes) probe.values],
        'classifying': classifying,
        'answers': answers,
      };

  @override
  bool? grade(covariant RulePuzzle puzzle) =>
      answers.length != examSize ? null : puzzle.score(probes, answers) >= 5;
}

/// The app keypad never accepts a pasted separator or an ambiguous number.
String inputDigit(String current, String key, {required int maxDigits}) {
  if (key.isEmpty) {
    return current.isEmpty ? '' : current.substring(0, current.length - 1);
  }
  if (key == '.') {
    return current.contains('.')
        ? current
        : '${current.isEmpty ? '0' : current}.';
  }
  final parts = current.split('.');
  if (parts.length == 2
      ? parts.last.length >= 6
      : parts.first.length >= maxDigits) {
    return current;
  }
  return current == '0' ? key : current + key;
}
