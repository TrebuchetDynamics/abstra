import 'package:flutter/material.dart';

import '../../core/drills/round.dart';
import '../../core/drills/rule.dart';
import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/gym_labels.dart';
import '../../l10n/l10n.dart';
import 'drill_controls.dart';
import 'drill_copy.dart';
import 'workout_controller.dart';

class RuleView extends StatelessWidget {
  const RuleView(this.puzzle, this.draft, this.controller, {super.key});
  final RulePuzzle puzzle;
  final RuleDraft draft;
  final WorkoutController controller;

  @override
  Widget build(BuildContext context) {
    if (draft.classifying) return _exam(context);
    if (draft.editing != null) return _editor(context);
    final s = context.l10n;
    final rule = puzzle.rule;
    final full = draft.probes.length >= RuleDraft.limit;
    final example = draft.wheels == puzzle.example;
    final repeated = draft.probes.contains(draft.wheels);
    final nudge = draft.nudge(rule);
    return DrillLayout(
      content: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.gymExample(s.spokenTriple(puzzle.example)),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, height: 1.12)),
            const SizedBox(height: 6),
            if (!full)
              Row(children: [
                for (final (index, value) in draft.wheels.values.indexed)
                  Expanded(
                      child: _NumberWheel(
                          index: index,
                          value: value,
                          onChange: (n) {
                            controller.key();
                            controller.edit(draft.turn(index, n));
                          },
                          onEdit: () => controller.edit(draft.edit(index)))),
              ]),
            if (full) const SizedBox(height: 10),
            Semantics(
                liveRegion: true,
                child: Text(
                    full
                        ? s.gymTestLimit
                        : nudge
                            ? s.gymNudge
                            : example
                                ? s.gymChangeNumbers
                                : repeated && draft.wheels != draft.probes.last
                                    ? s.gymDuplicate
                                    : s.gymTests(draft.probes.length),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.12,
                        fontWeight:
                            nudge ? FontWeight.w800 : FontWeight.w500))),
            const SizedBox(height: 6),
            for (final t in draft.probes)
              _TestLine(t,
                  positive: rule.accepts(t),
                  live: t == draft.probes.last,
                  label: rule.accepts(t) ? s.gymFits : s.gymDoesNotFit),
          ])),
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        if (!full)
          DrillButton(s.gymTest,
              station: Station.rule,
              onTap: example || repeated
                  ? null
                  : () {
                      controller.key();
                      controller.edit(draft.test());
                    }),
        TextButton(
            onPressed: () => controller.edit(draft.classify()),
            child: Text(s.gymKnow)),
      ]),
    );
  }

  Widget _editor(BuildContext context) {
    final s = context.l10n;
    final index = draft.editing!;
    return DrillLayout(
        field: Station.rule,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.gymWheelEntry(index + 1),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
          const SizedBox(height: 14),
          EntryDisplay(draft.entry, size: 80),
        ]),
        footer: Column(mainAxisSize: MainAxisSize.min, children: [
          NumberPad(
              entry: draft.entry,
              maxDigits: 2,
              onKey: controller.key,
              onChange: (text) => controller.edit(draft.edit(index, text))),
          DrillButton(s.gymWheelSet,
              station: Station.rule,
              onTap: draft.entry.isEmpty
                  ? null
                  : () => controller.edit(
                      (controller.currentDraft as RuleDraft).finishEdit())),
          TextButton(
              onPressed: () => controller.edit(draft.edit(index).finishEdit()),
              child: Text(s.gymCancel)),
        ]));
  }

  Widget _exam(BuildContext context) {
    final s = context.l10n;
    final index = draft.answers.length;
    final triple = puzzle.exam(draft.probes)[index];
    void answer(bool fits) {
      final updated = draft.answer(fits);
      if (updated.answers.length == RuleDraft.examSize) {
        controller.commit(updated);
      } else {
        controller.key();
        controller.edit(updated);
      }
    }

    // No correctness indication during the six classifications. In a
    // balanced set, earlier verdicts could give the last one away.
    return DrillLayout(
        field: Station.rule,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.gymClassify(index + 1),
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 19)),
          const SizedBox(height: 22),
          Semantics(
              liveRegion: true,
              child: PuzzleNumber(s.triple(triple),
                  size: 76, spoken: s.spokenTriple(triple))),
          const SizedBox(height: 22),
          Text(s.gymRuleGoal,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16)),
        ]),
        footer: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DrillButton(s.gymFits,
                  station: Station.rule, height: 68, onTap: () => answer(true)),
              const SizedBox(height: 10),
              DrillButton(s.gymDoesNotFit,
                  station: Station.rule,
                  height: 68,
                  onTap: () => answer(false)),
            ])));
  }
}

class _NumberWheel extends StatefulWidget {
  const _NumberWheel(
      {required this.index,
      required this.value,
      required this.onChange,
      required this.onEdit});
  final int index;
  final int value;
  final ValueChanged<int> onChange;
  final VoidCallback onEdit;
  @override
  State<_NumberWheel> createState() => _NumberWheelState();
}

class _NumberWheelState extends State<_NumberWheel> {
  late final _scroll = FixedExtentScrollController(initialItem: widget.value);
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(int step) {
    final n = (widget.value + step).clamp(0, 99);
    _scroll.jumpToItem(n);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final n = widget.value;
    final extent = largeType(context) ? 96.0 : 62.0;
    return Semantics(
        container: true,
        excludeSemantics: true,
        label: s.gymWheel(widget.index + 1),
        value: '$n',
        hint: s.gymWheelHint,
        increasedValue: n == 99 ? null : '${n + 1}',
        decreasedValue: n == 0 ? null : '${n - 1}',
        onIncrease: n == 99 ? null : () => _move(1),
        onDecrease: n == 0 ? null : () => _move(-1),
        onTap: widget.onEdit,
        child: GestureDetector(
            onTap: widget.onEdit,
            behavior: HitTestBehavior.opaque,
            child: Container(
                height: extent * 2.4,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                color: Colors.white,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                      height: extent,
                      decoration: BoxDecoration(
                          border: Border.all(color: GymColors.ink, width: 2))),
                  ListWheelScrollView.useDelegate(
                    controller: _scroll,
                    itemExtent: extent,
                    physics: const FixedExtentScrollPhysics(),
                    diameterRatio: 1.5,
                    onSelectedItemChanged: widget.onChange,
                    childDelegate: ListWheelChildBuilderDelegate(
                        childCount: 100,
                        builder: (context, number) => Center(
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('$number',
                                        style: figureStyle.copyWith(
                                            fontSize: n == number ? 56 : 24,
                                            color: GymColors.ink)))))),
                  ),
                ]))));
  }
}

class _TestLine extends StatelessWidget {
  const _TestLine(this.triple,
      {required this.positive, required this.label, this.live = false});
  final Triple triple;
  final String label;
  final bool positive;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final large = largeType(context);
    final values = Text(s.triple(triple),
        semanticsLabel: s.spokenTriple(triple),
        style: figureStyle.copyWith(fontSize: 17));
    final status = Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(positive ? Icons.check : Icons.close, size: 19),
      const SizedBox(width: 6),
      Flexible(
          child: Text(label,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
    ]);
    return MergeSemantics(
        child: Semantics(
            liveRegion: live,
            child: Container(
                constraints: const BoxConstraints(minHeight: 26),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                    border: Border(
                        top:
                            BorderSide(color: Theme.of(context).dividerColor))),
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [values, status])
                    : Row(children: [
                        Expanded(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: values)),
                        Expanded(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: status))
                      ]))));
  }
}

class RuleReveal extends StatelessWidget {
  const RuleReveal(this.puzzle, this.draft, this.passed, this.next,
      {super.key});
  final RulePuzzle puzzle;
  final RuleDraft draft;
  final bool passed;
  final Widget next;
  @override
  Widget build(BuildContext context) {
    final rule = puzzle.rule;
    final s = context.l10n;
    final score = puzzle.score(draft.probes, draft.answers);
    return DrillLayout(
        fitStatic: true,
        footer: next,
        content: RevealMotion(
            milliseconds: 300,
            builder: (context, t) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GradeLabel(passed),
                        Text(s.gymRuleScore(score),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17)),
                        const SizedBox(height: 12),
                        Semantics(
                            liveRegion: true,
                            child: Text(s.ruleText(rule),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 24,
                                    height: 1.13))),
                        const SizedBox(height: 16),
                        Text(s.gymOtherIdea,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text(s.ideaText(rule.idea),
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                height: 1.15)),
                        const SizedBox(height: 10),
                        if (draft.probes.isEmpty) Text(s.gymNoProbes),
                        for (final probe in draft.probes)
                          Opacity(
                              opacity: t,
                              child: _TestLine(probe,
                                  positive: rule.distinguishes(probe),
                                  label: rule.distinguishes(probe)
                                      ? s.gymRuledOut
                                      : s.gymPossible)),
                      ]),
                )));
  }
}
