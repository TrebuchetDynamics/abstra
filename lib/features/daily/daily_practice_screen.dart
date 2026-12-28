import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../core/repositories/learning_providers.dart';
import '../practice/practice_screen.dart';
import 'daily_session_providers.dart';

class DailyPracticeScreen extends ConsumerWidget {
  const DailyPracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(activeDailyPlanProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.dailyTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: plan.when(
        data: (value) => value.items.isEmpty
            ? Center(child: Text(context.l10n.noDailyActivities))
            : const _ActiveDailyPractice(),
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: Text(context.l10n.loadingDailyPractice),
          ),
        ),
        error: (error, _) => Center(
          child: OutlinedButton(
            onPressed: () {
              ref.invalidate(dailySessionPlanProvider);
              ref.invalidate(activeDailyPlanProvider);
            },
            child: Text(context.l10n.retryDailyPractice),
          ),
        ),
      ),
    );
  }
}

class _ActiveDailyPractice extends ConsumerWidget {
  const _ActiveDailyPractice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dailyPracticeSessionControllerProvider);
    final controller =
        ref.read(dailyPracticeSessionControllerProvider.notifier);
    return PracticeSessionView(
      state: state,
      controller: controller,
      doneLabel: context.l10n.backToLibrary,
      onDone: () {
        ref.invalidate(conceptMasteriesProvider);
        context.goNamed('home');
      },
    );
  }
}
