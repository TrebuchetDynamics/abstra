import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/drills/estimate.dart';
import '../../core/drills/round.dart';
import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/l10n.dart';
import 'drill_controls.dart';
import 'drill_copy.dart';
import 'workout_controller.dart';

class EstimateView extends StatelessWidget {
  const EstimateView(this.puzzle, this.draft, this.controller, {super.key});
  final Estimate puzzle;
  final EstimateDraft draft;
  final WorkoutController controller;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final numbers = GymNumbers.of(context);
    return DrillLayout(
      field: Station.estimate,
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(s.gymEstimateGoal(numbers.value(puzzle.tolerance)),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        PuzzleNumber(numbers.expression(puzzle),
            size: 92, spoken: numbers.spoken(s, puzzle)),
        if (puzzle.kind == EstimateKind.growth)
          ExcludeSemantics(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Text(numbers.spoken(s, puzzle),
                      textAlign: TextAlign.center))),
      ]),
      footer: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: EntryDisplay(draft.entry)),
        NumberPad(
            entry: draft.entry,
            decimal: true,
            maxDigits: 12,
            onKey: controller.key,
            onChange: (entry) => controller.edit(EstimateDraft(entry))),
        DrillButton(s.gymCommit,
            station: Station.estimate,
            onTap: draft.entry.isEmpty
                ? null
                : () => controller.commit(controller.currentDraft)),
      ]),
    );
  }
}

class EstimateReveal extends StatelessWidget {
  const EstimateReveal(this.puzzle, this.draft, this.passed, this.next,
      {super.key});
  final Estimate puzzle;
  final EstimateDraft draft;
  final bool passed;
  final Widget next;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final numbers = GymNumbers.of(context);
    final guess = num.parse(draft.entry);
    final error = puzzle.percentOff(guess);
    final factor = puzzle.factor(guess);
    final actual = numbers.value(puzzle.exact);
    final input = numbers.typing(draft.entry);
    final low = numbers.value(puzzle.exact * (1 - puzzle.tolerance / 100), 3);
    final high = numbers.value(puzzle.exact * (1 + puzzle.tolerance / 100), 3);
    final scale = guess == 0
        ? s.gymScaleZero(actual, low, high)
        : s.gymScale(input, actual, low, high);
    return DrillLayout(
        fitStatic: true,
        footer: next,
        content: RevealMotion(builder: (context, t) {
          final slide = Curves.easeOutCubic
              .transform(((t - 0.16) / 0.84).clamp(0.0, 1.0));
          return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GradeLabel(passed),
                  const SizedBox(height: 8),
                  PuzzleNumber(
                      s.gymOff(numbers.percent(error,
                          missedLimit: passed ? null : puzzle.tolerance)),
                      size: 45),
                  if (factor != null)
                    Text(s.gymFactor(numbers.value(factor, 1)),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 18),
                  Text(s.gymGuess(input),
                      textAlign: TextAlign.center,
                      style: figureStyle.copyWith(fontSize: 18)),
                  Semantics(
                      container: true,
                      image: true,
                      label: scale,
                      child: CustomPaint(
                          size: const Size(double.infinity, 72),
                          painter: _EstimateLine(puzzle, guess, slide,
                              Theme.of(context).colorScheme.onSurface))),
                  Opacity(
                      opacity: slide,
                      child: Text(s.gymExact(actual),
                          textAlign: TextAlign.center,
                          style: figureStyle.copyWith(fontSize: 22))),
                  const SizedBox(height: 18),
                  const Divider(),
                  Text(s.gymShortcut,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(numbers.tip(s, puzzle),
                      style: const TextStyle(fontSize: 18, height: 1.25)),
                ],
              ));
        }));
  }
}

class _EstimateLine extends CustomPainter {
  const _EstimateLine(this.puzzle, this.guess, this.progress, this.ink);
  final Estimate puzzle;
  final num guess;
  final double progress;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final tolerance = puzzle.tolerance / 100;
    // Map ratios, so half and double are equally distant. Zero has no log
    // and gets a separate mark at the left end of the line.
    final logGuess = guess == 0 ? 0.0 : math.log(guess / puzzle.exact);
    final low = math.log(1 - tolerance);
    final high = math.log(1 + tolerance);
    final lower = math.min(logGuess, low * 2.6);
    final upper = math.max(logGuess, high * 2.6);
    final left = guess == 0 ? 36.0 : 12.0;
    double x(double logRatio) =>
        left + (size.width - left - 12) * (logRatio - lower) / (upper - lower);
    final band = Rect.fromLTRB(x(low), y - 10, x(high), y + 10);
    final paint = Paint()..color = GymColors.yellow;
    canvas.drawRect(band, paint);
    paint
      ..color = ink
      ..strokeWidth = 2;
    for (final edge in [band.left, band.right]) {
      canvas.drawLine(Offset(edge, y - 10), Offset(edge, y + 10), paint);
    }
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    final mark = guess == 0 ? 8.0 : x(logGuess);
    canvas.drawLine(Offset(mark, y - 23), Offset(mark, y), paint);
    canvas.drawCircle(Offset(mark, y - 23), 6, paint);
    if (progress == 0) return;
    final target = x(0);
    final moving = target + (size.width - target - 8) * (1 - progress);
    paint
      ..color = GymColors.red
      ..strokeWidth = 4;
    canvas.drawLine(Offset(moving, y), Offset(moving, y + 18), paint);
    canvas.drawPath(
        Path()
          ..moveTo(moving, y + 12)
          ..lineTo(moving - 8, y + 26)
          ..lineTo(moving + 8, y + 26)
          ..close(),
        paint);
  }

  @override
  bool shouldRepaint(_EstimateLine old) =>
      old.progress != progress ||
      old.ink != ink ||
      old.guess != guess ||
      old.puzzle != puzzle;
}
