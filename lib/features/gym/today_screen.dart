import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import 'barbell.dart';
import 'workout_controller.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen>
    with WidgetsBindingObserver {
  Timer? _rollover;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    final now = ref.read(workoutClockProvider)();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _rollover?.cancel();
    _rollover = Timer(tomorrow.difference(now), _refresh);
  }

  void _refresh() {
    ref.invalidate(gymOverviewProvider);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _rollover?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Scaffold(
        body: ref.watch(gymOverviewProvider).when(
              data: (gym) {
                final button = gym.hasWorkout
                    ? s.gymResume
                    : gym.finishedToday
                        ? s.gymAgain
                        : s.gymStartWorkout;
                final tight = MediaQuery.sizeOf(context).height < 700;
                return Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: 20, vertical: tight ? 8 : 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              children: [
                                Semantics(
                                    header: true,
                                    child: Text(s.gymToday,
                                        style: const TextStyle(
                                            fontSize: 36,
                                            height: 1.15,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -1.2))),
                                if (gym.streak > 0)
                                  Text(s.gymStreak(gym.streak),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                              ]),
                          SizedBox(height: tight ? 4 : 26),
                          Barbell(levels: gym.levels),
                          SizedBox(height: tight ? 8 : 26),
                          FilledButton(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(60)),
                            onPressed: () => context.goNamed('workout'),
                            child: Text(button,
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w800)),
                          ),
                          SizedBox(height: tight ? 12 : 28),
                          StationRows(
                              levels: gym.levels,
                              practicing: gym.practicing,
                              practice: (station) =>
                                  context.goNamed('workout', extra: station)),
                        ]),
                  ),
                ));
              },
              error: (_, __) => Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s.gymLoadError),
                TextButton(onPressed: _refresh, child: Text(s.retry)),
              ])),
              loading: () => const Center(child: CircularProgressIndicator()),
            ));
  }
}

class ProgressLevels extends ConsumerWidget {
  const ProgressLevels({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(gymOverviewProvider)
      .when(
        data: (gym) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
              header: true,
              child: Text(context.l10n.gymStations,
                  style: Theme.of(context).textTheme.titleLarge)),
          Barbell(levels: gym.levels),
          StationRows(levels: gym.levels),
          const SizedBox(height: 28),
        ]),
        loading: () => const LinearProgressIndicator(),
        error: (_, __) => TextButton(
            onPressed: () => ref.invalidate(gymOverviewProvider),
            child: Text(context.l10n.retry)),
      );
}
