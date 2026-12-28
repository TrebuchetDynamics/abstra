import 'package:flutter/material.dart';

import '../../core/drills/station.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/gym_labels.dart';
import '../../l10n/l10n.dart';

/// A station always occupies the same two positions. A level adds 6 dp to
/// each plate so the player's progress is visible without a second chart.
class Barbell extends StatelessWidget {
  const Barbell({super.key, required this.levels, this.before});
  final Map<Station, int> levels;
  final Map<Station, int>? before;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final ink = Theme.of(context).colorScheme.onSurface;
    return Semantics(
        container: true,
        image: true,
        excludeSemantics: true,
        label: [
          s.gymBarbell,
          for (final station in Station.values)
            s.gymStationLevel(s.stationName(station), levels[station]!)
        ].join('. '),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
              height: 112,
              child: LayoutBuilder(builder: (context, box) {
                final width = (box.maxWidth * 0.084).clamp(12.0, 34.0);
                Widget plate(Station station) {
                  final level = levels[station]!;
                  return TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: (before?[station] ?? level).toDouble(),
                          end: level.toDouble()),
                      duration: gymMotion(context, 280),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Container(
                            width: width,
                            height: 44 + 6 * value,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: station.color,
                                border: Border.all(
                                    color: GymColors.ink, width: 1.6),
                                borderRadius:
                                    const BorderRadius.all(Radius.circular(4))),
                            child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 1),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('$level',
                                        style: figureStyle.copyWith(
                                            color: station.foreground,
                                            fontSize: 18)))),
                          ));
                }

                return Stack(alignment: Alignment.center, children: [
                  Container(height: 9, color: ink),
                  Row(children: [
                    const SizedBox(width: 6),
                    for (final station in Station.values.reversed)
                      plate(station),
                    Expanded(
                        child: Center(
                            child: Container(
                                width: width,
                                height: 9,
                                color: GymColors.yellow))),
                    for (final station in Station.values) plate(station),
                    const SizedBox(width: 6),
                  ]),
                ]);
              })),
        )));
  }
}

/// The outline keeps the white station distinct on light surfaces.
class StationSwatch extends StatelessWidget {
  const StationSwatch(this.station, {super.key});
  final Station station;
  @override
  Widget build(BuildContext context) => Container(
        height: 32,
        width: 10,
        decoration: BoxDecoration(
            color: station.color,
            border: station == Station.rule
                ? Border.all(color: GymColors.ink, width: 1.5)
                : null),
      );
}

class StationRows extends StatelessWidget {
  const StationRows(
      {super.key,
      required this.levels,
      this.practicing = const {},
      this.practice});
  final Map<Station, int> levels;
  final Set<Station> practicing;
  final ValueChanged<Station>? practice;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final station in Station.values) ...[
        const Divider(height: 1),
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              StationSwatch(station),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(s.stationName(station),
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1.16)),
                    const SizedBox(height: 1),
                    Text(s.level(levels[station]!),
                        style: TextStyle(
                            fontSize: 14,
                            fontFeatures: figureStyle.fontFeatures,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    if (large && practice != null)
                      _practiceButton(context, station),
                  ])),
              if (!large && practice != null) _practiceButton(context, station),
            ])),
      ],
    ]);
  }

  Widget _practiceButton(BuildContext context, Station station) {
    final s = context.l10n;
    final resuming = practicing.contains(station);
    void tap() => practice!(station);
    return Semantics(
        button: true,
        onTap: tap,
        excludeSemantics: true,
        label: resuming
            ? s.gymResumeStation(s.stationName(station))
            : s.gymPracticeStation(s.stationName(station)),
        child: OutlinedButton(
            key: ValueKey(station),
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            onPressed: tap,
            child: Text(resuming ? s.gymResume : s.practice)));
  }
}
