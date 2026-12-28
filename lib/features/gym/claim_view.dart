import 'package:flutter/material.dart';

import '../../core/drills/claim.dart';
import '../../core/drills/round.dart';
import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/gym_labels.dart';
import '../../l10n/l10n.dart';
import 'drill_controls.dart';
import 'drill_copy.dart';
import 'workout_controller.dart';

class ClaimView extends StatefulWidget {
  const ClaimView(this.puzzle, this.draft, this.controller, {super.key});
  final ClaimPuzzle puzzle;
  final ClaimDraft draft;
  final WorkoutController controller;

  @override
  State<ClaimView> createState() => _ClaimViewState();
}

class _ClaimViewState extends State<ClaimView> {
  InputIssue? _issue;

  void _try() {
    final draft = widget.controller.currentDraft as ClaimDraft;
    final claim = widget.puzzle.claim;
    final issue = draft.issue(claim);
    if (issue != null) {
      setState(() => _issue = issue);
      return;
    }
    final next = draft.probe(claim);
    if (next.grade(widget.puzzle) != null) {
      widget.controller.commit(next);
    } else {
      widget.controller.key();
      widget.controller.edit(next);
    }
  }

  void _decide(ClaimDecision decision) {
    final draft = widget.controller.currentDraft as ClaimDraft;
    widget.controller.commit(
        ClaimDraft(tries: draft.tries, entry: draft.entry, decision: decision));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final claim = widget.puzzle.claim;
    final draft = widget.draft;
    final large = largeType(context);
    final statement = Text(s.claimText(claim),
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800, height: 1.12));
    final domain = Text(s.domain(claim),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 15, height: 1.1));
    final prompt = Column(mainAxisSize: MainAxisSize.min, children: [
      statement,
      const SizedBox(height: 6),
      domain,
    ]);
    final full = draft.tries.length == ClaimDraft.limit;
    final label = switch (_issue) {
      InputIssue.duplicate => s.gymDuplicate,
      InputIssue.outOfRange => s.gymInvalid,
      null when draft.tries.isEmpty => s.gymFirstTry,
      null => s.gymTryCount(draft.tries.length + 1),
    };
    return DrillLayout(
        field: Station.claim,
        content: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: large
                ? prompt
                : LayoutBuilder(
                    builder: (context, box) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(width: box.maxWidth, child: prompt)))),
        footer: Column(mainAxisSize: MainAxisSize.min, children: [
          _Tries(claim, draft.tries),
          if (full)
            Padding(
                padding: const EdgeInsets.all(12),
                child: Semantics(
                    liveRegion: true,
                    child: Text(s.gymClaimLimit, textAlign: TextAlign.center)))
          else ...[
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  Expanded(
                      flex: 3,
                      child: Semantics(
                          liveRegion: true,
                          child: Text(label,
                              style: TextStyle(
                                  height: 1.05,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _issue == null
                                      ? null
                                      : Theme.of(context).colorScheme.error)))),
                  Expanded(flex: 2, child: EntryDisplay(draft.entry, size: 34)),
                ])),
            NumberPad(
                entry: draft.entry,
                onKey: widget.controller.key,
                onChange: (entry) {
                  if (_issue != null) setState(() => _issue = null);
                  widget.controller
                      .edit(ClaimDraft(entry: entry, tries: draft.tries));
                }),
            DrillButton(s.gymTry,
                station: Station.claim,
                height: 48,
                onTap: draft.entry.isEmpty ? null : _try),
          ],
          Row(children: [
            Expanded(
                child: TextButton(
                    onPressed: () => _decide(ClaimDecision.always),
                    child: Text(s.gymAlways, textAlign: TextAlign.center))),
            Expanded(
                child: TextButton(
                    onPressed: () => _decide(ClaimDecision.stuck),
                    child: Text(s.gymStuck, textAlign: TextAlign.center))),
          ]),
        ]));
  }
}

class _Tries extends StatelessWidget {
  const _Tries(this.claim, this.tries);
  final Claim claim;
  final List<int> tries;
  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, n) in tries.indexed)
          Semantics(
              container: true,
              liveRegion: i == tries.length - 1,
              child: Container(
                  constraints: const BoxConstraints(minHeight: 19),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _work(context, n))),
      ]);

  Widget _work(BuildContext context, int n) {
    final text = Text(context.l10n.worked(claim, n),
        style: TextStyle(
            fontFeatures: figureStyle.fontFeatures,
            height: 1.15,
            fontSize: 15,
            fontWeight: n == tries.last ? FontWeight.w700 : FontWeight.w500));
    return largeType(context)
        ? text
        : FittedBox(fit: BoxFit.scaleDown, child: text);
  }
}

class ClaimReveal extends StatelessWidget {
  const ClaimReveal(this.puzzle, this.draft, this.passed, this.next,
      {super.key});
  final ClaimPuzzle puzzle;
  final ClaimDraft draft;
  final bool passed;
  final Widget next;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final claim = puzzle.claim;
    final broken = draft.broke(claim);
    final heading = broken
        ? s.gymBroken(draft.tries.last)
        : claim.counterexample == null
            ? s.gymTrue
            : s.gymCounterexample(claim.counterexample!);
    return DrillLayout(
        fitStatic: true,
        footer: next,
        content: RevealMotion(
            milliseconds: broken ? 480 : 260,
            builder: (context, t) {
              final scale =
                  broken ? 0.76 + 0.24 * Curves.easeOutBack.transform(t) : 1.0;
              return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                        color: broken ? GymColors.yellow : Station.claim.color,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 14),
                            child: Column(children: [
                              GradeLabel(passed,
                                  color: broken ? GymColors.ink : Colors.white),
                              const SizedBox(height: 10),
                              Semantics(
                                  liveRegion: true,
                                  child: Transform.scale(
                                      scale: scale,
                                      child: Text(heading,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: broken
                                                  ? GymColors.ink
                                                  : Colors.white,
                                              fontSize: broken ? 34 : 27,
                                              height: 1.1,
                                              fontWeight: FontWeight.w800)))),
                            ]))),
                    _Tries(claim, draft.tries),
                    Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(s.proof(claim),
                            style: const TextStyle(
                                fontSize: 19,
                                height: 1.28,
                                fontWeight: FontWeight.w600))),
                  ]);
            }));
  }
}
