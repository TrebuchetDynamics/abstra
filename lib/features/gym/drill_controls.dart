import 'package:flutter/material.dart';

import '../../core/drills/round.dart';
import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/l10n.dart';
import 'drill_copy.dart';

bool largeType(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 17;

/// Reserve the bottom of a small phone for the controls. At large type or
/// in landscape, let every line and control keep its intrinsic height.
class DrillLayout extends StatelessWidget {
  const DrillLayout(
      {super.key,
      required this.content,
      this.footer,
      this.field,
      this.fitStatic = false});
  final Widget content;
  final Widget? footer;
  final Station? field;

  // Only use this for display text, never for controls. Large text always wraps.
  final bool fitStatic;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scroll =
            largeType(context) || box.maxHeight < 510 || box.maxWidth < 340;
        final panel = Container(
          alignment: Alignment.center,
          width: double.infinity,
          decoration: BoxDecoration(
              color: field?.color,
              border: field == Station.rule
                  ? Border.all(width: 2, color: GymColors.ink)
                  : null),
          child: DefaultTextStyle.merge(
              style: TextStyle(color: field?.foreground),
              child: fitStatic && !scroll
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(width: box.maxWidth, child: content))
                  : content),
        );
        if (scroll) {
          return SingleChildScrollView(
            child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (field != null)
                        ColoredBox(
                            color: field!.color,
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                child: panel))
                      else
                        panel,
                      if (footer != null) footer!,
                    ])),
          );
        }
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: panel),
              if (footer != null) footer!,
            ]);
      });
}

class DrillButton extends StatelessWidget {
  const DrillButton(this.label,
      {super.key,
      required this.station,
      required this.onTap,
      this.height = 52});
  final String label;
  final Station station;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: Size.fromHeight(height),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          backgroundColor: station.color,
          foregroundColor: station.foreground,
          disabledBackgroundColor:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          disabledForegroundColor:
              Theme.of(context).colorScheme.onSurfaceVariant,
          side: station == Station.rule
              ? const BorderSide(color: GymColors.ink, width: 2)
              : null,
          shape: const RoundedRectangleBorder(),
        ),
        onPressed: onTap,
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, height: 1.1)),
      );
}

class PuzzleNumber extends StatelessWidget {
  const PuzzleNumber(this.value,
      {super.key, this.size = 84, this.spoken, this.color});
  final String value;
  final String? spoken;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                semanticsLabel: spoken,
                maxLines: 1,
                style: figureStyle.copyWith(
                    fontSize: size, color: color, letterSpacing: -1.6))),
      );
}

class EntryDisplay extends StatelessWidget {
  const EntryDisplay(this.entry, {super.key, this.size = 44});
  final String entry;
  final double size;
  @override
  Widget build(BuildContext context) {
    final displayed = GymNumbers.of(context).typing(entry);
    return Semantics(
        container: true,
        liveRegion: true,
        label: context.l10n.gymAnswer,
        value: displayed.isEmpty ? context.l10n.gymEnter : displayed,
        excludeSemantics: true,
        child: Center(
            child:
                PuzzleNumber(displayed.isEmpty ? '—' : displayed, size: size)));
  }
}

class NumberPad extends StatelessWidget {
  const NumberPad(
      {super.key,
      required this.entry,
      required this.onChange,
      required this.onKey,
      this.decimal = false,
      this.maxDigits = 8});
  final String entry;
  final ValueChanged<String> onChange;
  final VoidCallback onKey;
  final bool decimal;
  final int maxDigits;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final mark = GymNumbers.of(context).decimal;
    final color = Theme.of(context).colorScheme.onSurface;
    // Several taps can arrive before Flutter builds the next frame. Each
    // callback must continue from the last tap, not the last frame.
    var buffer = entry;
    Widget key(String digit) {
      final erase = digit.isEmpty;
      final extra = digit == '.';
      final label = erase
          ? s.gymBackspace
          : extra
              ? (decimal ? s.gymDecimal : s.gymClear)
              : digit;
      void tap() {
        onKey();
        final updated = extra && !decimal
            ? ''
            : inputDigit(buffer, digit, maxDigits: maxDigits);
        if (updated == buffer) return;
        buffer = updated;
        onChange(updated);
      }

      return Expanded(
          child: Semantics(
        label: label,
        button: true,
        onTap: tap,
        excludeSemantics: true,
        child: InkWell(
          onTap: tap,
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: Theme.of(context).dividerColor))),
            child: erase
                ? Icon(Icons.backspace_outlined, color: color)
                : extra && !decimal
                    ? Text(s.gymClear,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15))
                    : Text(extra ? mark : digit,
                        style:
                            figureStyle.copyWith(fontSize: 27, color: color)),
          ),
        ),
      ));
    }

    return Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final start in [1, 4, 7])
            Row(children: [
              key('$start'),
              key('${start + 1}'),
              key('${start + 2}')
            ]),
          Row(children: [key('.'), key('0'), key('')]),
        ]));
  }
}

class GradeLabel extends StatelessWidget {
  const GradeLabel(this.passed, {super.key, this.color});
  final bool passed;
  final Color? color;
  @override
  Widget build(BuildContext context) => Semantics(
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(passed ? Icons.check_circle_outline : Icons.close,
              size: 20, color: color),
          const SizedBox(width: 6),
          Text(passed ? context.l10n.gymPassed : context.l10n.gymMissed,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  height: 1.1)),
        ],
      ));
}

/// The entire reveal can be skipped, including by screen reader users.
class RevealMotion extends StatefulWidget {
  const RevealMotion(
      {super.key, required this.builder, this.milliseconds = 600});
  final Widget Function(BuildContext, double) builder;
  final int milliseconds;
  @override
  State<RevealMotion> createState() => _RevealMotionState();
}

class _RevealMotionState extends State<RevealMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.milliseconds))
    ..forward();
  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
      return widget.builder(context, 1);
    }
    return AnimatedBuilder(
        animation: _motion,
        builder: (context, _) {
          final child = widget.builder(context, _motion.value);
          if (_motion.isCompleted) return child;
          return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _motion.value = 1,
              child: Semantics(hint: context.l10n.gymSkipReveal, child: child));
        });
  }
}
