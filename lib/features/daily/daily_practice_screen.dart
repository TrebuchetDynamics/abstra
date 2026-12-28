import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/repositories/learning_providers.dart';
import '../practice/practice_screen.dart';
import 'daily_session_providers.dart';

class DailyPracticeScreen extends ConsumerWidget {
  const DailyPracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(dailySessionPlanProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Abstra Daily',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: plan.when(
        data: (value) => value.items.isEmpty
            ? const Center(child: Text('No daily activities are available.'))
            : const _ActiveDailyPractice(),
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: const Text('Loading daily practice…'),
          ),
        ),
        error: (error, _) => Center(
          child: OutlinedButton(
            onPressed: () => ref.invalidate(dailySessionPlanProvider),
            child: const Text('Try loading daily practice again'),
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
      doneLabel: 'Back to library',
      onDone: () {
        ref.invalidate(conceptMasteriesProvider);
        context.goNamed('home');
      },
    );
  }
}
