import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/drills/claim.dart';
import '../../core/drills/estimate.dart';
import '../../core/drills/hold.dart';
import '../../core/drills/round.dart';
import '../../core/drills/rule.dart';
import '../../core/drills/station.dart';
import '../../core/drills/workout.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/gym_labels.dart';
import '../../l10n/l10n.dart';
import 'barbell.dart';
import 'claim_view.dart';
import 'drill_controls.dart';
import 'drill_copy.dart';
import 'estimate_view.dart';
import 'hold_view.dart';
import 'rule_view.dart';
import 'workout_controller.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key, this.solo});
  final Station? solo;

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  bool _closing = false;
  bool _summary = false;

  Future<void> _close() async {
    if (_closing) return;
    setState(() => _closing = true);
    await ref.read(workoutProvider(widget.solo).notifier).settled;
    if (!mounted) return;
    ref.invalidate(gymOverviewProvider);
    context.goNamed('today');
  }

  @override
  Widget build(BuildContext context) {
    final provider = workoutProvider(widget.solo);
    final current = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _close();
        },
        child: Scaffold(
            body: AbsorbPointer(
                absorbing: _closing,
                child: current.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(context.l10n.gymLoadError),
                    TextButton(
                        onPressed: () => ref.invalidate(provider),
                        child: Text(context.l10n.retry)),
                    TextButton(
                        onPressed: _close, child: Text(context.l10n.gymClose)),
                  ])),
                  data: (run) {
                    if (_summary) return _Summary(run, _close);
                    final body = run.result == null
                        ? _play(run, controller)
                        : _reveal(run, controller);
                    final onHold =
                        body is HoldView && !body.draft.asking(body.puzzle);
                    return Column(children: [
                      _WorkoutBar(run, _close, onHold ? body.advance : null),
                      Expanded(
                          child: Center(
                              child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 620),
                                  child: KeyedSubtree(
                                      key: ValueKey(run.attemptId),
                                      child: body)))),
                    ]);
                  },
                ))));
  }

  Widget _play(Workout run, WorkoutController controller) =>
      switch (run.draft) {
        EstimateDraft d => EstimateView(run.puzzle as Estimate, d, controller),
        HoldDraft d => HoldView(run.puzzle as Hold, d, controller),
        ClaimDraft d => ClaimView(run.puzzle as ClaimPuzzle, d, controller),
        RuleDraft d => RuleView(run.puzzle as RulePuzzle, d, controller),
      };

  Widget _reveal(Workout run, WorkoutController controller) {
    final passed = run.result!.passed;
    final s = context.l10n;
    final next = DrillButton(
        run.solo != null
            ? s.gymDone
            : run.finished
                ? s.gymResults
                : s.gymNext,
        station: run.puzzle.station,
        height: 48, onTap: () {
      if (run.solo != null) {
        _close();
      } else if (run.finished) {
        setState(() => _summary = true);
      } else {
        controller.next();
      }
    });
    return switch (run.draft) {
      EstimateDraft d =>
        EstimateReveal(run.puzzle as Estimate, d, passed, next),
      HoldDraft d =>
        HoldReveal(run.puzzle as Hold, d, passed, controller, next),
      ClaimDraft d => ClaimReveal(run.puzzle as ClaimPuzzle, d, passed, next),
      RuleDraft d => RuleReveal(run.puzzle as RulePuzzle, d, passed, next),
    };
  }
}

class _WorkoutBar extends StatelessWidget {
  const _WorkoutBar(this.run, this.close, this.advance);
  final Workout run;
  final VoidCallback close;
  final VoidCallback? advance;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final station = run.puzzle.station;
    final ink = station.foreground;
    return ColoredBox(
        color: station.color,
        child: Row(children: [
          IconButton(
              tooltip: s.gymClose,
              onPressed: close,
              color: ink,
              icon: const Icon(Icons.close)),
          Expanded(
              child: Semantics(
                  label: s.gymRound(run.position + 1, run.count),
                  value: s.stationName(station),
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: advance,
                      excludeFromSemantics: true,
                      child: SizedBox(
                          height: 48,
                          child: Padding(
                              padding: const EdgeInsets.only(right: 18),
                              child: Row(children: [
                                for (var index = 0; index < run.count; index++)
                                  Expanded(
                                    child: Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 2),
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: index < run.position ||
                                                  (index == run.position &&
                                                      run.result != null)
                                              ? ink
                                              : null,
                                          border: Border.all(
                                              color: ink,
                                              width: index == run.position
                                                  ? 2
                                                  : 0.8),
                                        ),
                                        child: index == run.position &&
                                                run.result == null
                                            ? FractionallySizedBox(
                                                alignment: Alignment.centerLeft,
                                                widthFactor: 0.5,
                                                child: ColoredBox(color: ink))
                                            : null),
                                  )
                              ])))))),
        ]));
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.run, this.done);
  final Workout run;
  final VoidCallback done;

  String _best(BuildContext context) {
    final s = context.l10n;
    final estimates = run.results.where((r) => r.errorPercent != null).toList()
      ..sort((a, b) => a.errorPercent!.compareTo(b.errorPercent!));
    final closest = estimates.first;
    if (!estimates.any((r) => r.passed)) {
      if (run.result!.passed) {
        final draft = run.draft as RuleDraft;
        return s.gymBestRule(
            (run.puzzle as RulePuzzle).score(draft.probes, draft.answers));
      }
      final hold = run.results
          .where((r) => r.station == Station.hold && r.passed)
          .lastOrNull;
      if (hold != null) return s.gymBestHold(Hold.stepCount(hold.playedLevel));
      if (run.results.any((r) => r.station == Station.claim && r.passed)) {
        return s.gymBestClaim;
      }
    }
    return s.gymClosest(GymNumbers.of(context).percent(closest.errorPercent!));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final levels = run.finalLevels;
    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                        header: true,
                        child: Text(s.gymComplete,
                            style: const TextStyle(
                                fontSize: 30,
                                height: 1.12,
                                fontWeight: FontWeight.w800))),
                    const SizedBox(height: 6),
                    Text(s.gymPassCount(run.count, run.passes),
                        style: figureStyle.copyWith(fontSize: 24)),
                    Barbell(before: run.initialLevels, levels: levels),
                    Text(s.gymChanges,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    for (final station in Station.values)
                      _Change(station, run.initialLevels[station]!,
                          levels[station]!),
                    const Divider(height: 20),
                    Text(s.gymBest,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(_best(context),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 20)),
                    const SizedBox(height: 20),
                    FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54)),
                        onPressed: done,
                        child: Text(s.gymDone)),
                  ],
                ))));
  }
}

class _Change extends StatelessWidget {
  const _Change(this.station, this.before, this.after);
  final Station station;
  final int before;
  final int after;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final name = s.stationName(station);
    return Semantics(
        container: true,
        excludeSemantics: true,
        label: s.gymChange(name, before, after),
        child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              StationSwatch(station),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600))),
              Text('$before → $after',
                  style: figureStyle.copyWith(fontSize: 18)),
            ])));
  }
}
