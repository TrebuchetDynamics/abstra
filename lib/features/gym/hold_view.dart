import 'package:flutter/material.dart';

import '../../core/drills/hold.dart';
import '../../core/drills/round.dart';
import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/l10n.dart';
import 'drill_controls.dart';
import 'drill_copy.dart';
import 'workout_controller.dart';

class HoldView extends StatelessWidget {
  const HoldView(this.puzzle, this.draft, this.controller, {super.key});
  final Hold puzzle;
  final HoldDraft draft;
  final WorkoutController controller;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    if (draft.asking(puzzle)) {
      return DrillLayout(
          field: Station.hold,
          content: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(s.gymHoldPrompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 29,
                      height: 1.12))),
          footer: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: EntryDisplay(draft.entry)),
            NumberPad(
                entry: draft.entry,
                onKey: controller.key,
                onChange: (entry) =>
                    controller.edit(HoldDraft(draft.step, entry))),
            DrillButton(s.gymCommit,
                station: Station.hold,
                onTap: draft.entry.isEmpty
                    ? null
                    : () => controller.commit(controller.currentDraft)),
          ]));
    }
    final step = draft.step == 0 ? null : puzzle.steps[draft.step - 1];
    final label = step == null
        ? s.gymHoldStart
        : s.gymHoldStep(draft.step, puzzle.steps.length);
    final visual = step == null
        ? '${puzzle.start}'
        : '${step.operation.symbol} ${step.operand}';
    final spoken =
        step == null ? s.gymHoldStartValue(visual) : s.operation(step);
    return Semantics(
        liveRegion: true,
        button: true,
        onTap: advance,
        child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: advance,
            excludeFromSemantics: true,
            child: DrillLayout(
                field: Station.hold,
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 24),
                  PuzzleNumber(visual, size: 96, spoken: spoken),
                  const SizedBox(height: 48),
                  Text(s.gymHoldTap,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18)),
                ]))));
  }

  void advance() {
    controller.key();
    controller.edit(HoldDraft(draft.step + 1));
  }
}

class HoldReveal extends StatelessWidget {
  const HoldReveal(
      this.puzzle, this.draft, this.passed, this.controller, this.next,
      {super.key});
  final Hold puzzle;
  final HoldDraft draft;
  final bool passed;
  final WorkoutController controller;
  final Widget next;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final totals = puzzle.totals;
    final large = largeType(context);
    final answer = s.gymHoldAnswer(draft.entry, totals.last.toString());
    final compact = puzzle.steps.length >= 8;
    final heading = Column(mainAxisSize: MainAxisSize.min, children: [
      if (compact && !large)
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(children: [
              GradeLabel(passed),
              const SizedBox(width: 10),
              Text(answer,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ]))
      else ...[
        GradeLabel(passed),
        const SizedBox(height: 4),
        Text(answer,
            textAlign: TextAlign.center,
            style: figureStyle.copyWith(fontSize: 20)),
      ],
      if (!passed)
        Text(s.gymHoldSlip,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.1)),
    ]);
    return DrillLayout(
        footer: next,
        content: RevealMotion(
            milliseconds: 650,
            builder: (context, t) {
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: compact && !large
                        ? ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 38),
                            child: FittedBox(
                                fit: BoxFit.scaleDown, child: heading))
                        : heading),
                if (!compact) const SizedBox(height: 14),
                for (final (index, step) in puzzle.steps.indexed)
                  Opacity(
                      opacity:
                          (t * puzzle.steps.length - index).clamp(0.0, 1.0),
                      child: _StepLine(
                        index: index,
                        step: step,
                        start: totals[index],
                        end: totals[index + 1],
                        selected: draft.slip == index,
                        onTap: passed || t < 1
                            ? null
                            : () => controller.slip(index),
                      )),
              ]);
            }));
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine(
      {required this.index,
      required this.step,
      required this.start,
      required this.end,
      required this.selected,
      required this.onTap});
  final int index;
  final HoldStep step;
  final int start;
  final int end;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Semantics(
        container: true,
        button: onTap != null,
        selected: onTap == null ? null : selected,
        onTap: onTap,
        excludeSemantics: true,
        label: s.gymHoldLine(index + 1, '$start', s.operation(step), '$end'),
        child: Material(
            color: selected ? GymColors.yellow : Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: Theme.of(context).dividerColor))),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    SizedBox(
                        width: 28,
                        child: selected
                            ? const Icon(Icons.check, color: GymColors.ink)
                            : Text('${index + 1}', style: figureStyle)),
                    Expanded(
                        child: Text(
                            s.gymHoldEquation('$start', step.operation.symbol,
                                '${step.operand}', '$end'),
                            textAlign: TextAlign.center,
                            style: figureStyle.copyWith(
                                fontSize: 21,
                                color: selected ? GymColors.ink : null))),
                    const SizedBox(width: 28),
                  ])),
            )));
  }
}
