import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'daily_session_planner.dart';
import 'daily_session_providers.dart';

class DailySessionScreen extends ConsumerWidget {
  const DailySessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(dailySessionPlanProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily session'),
        actions: [
          IconButton(
            tooltip: 'Configure daily session',
            onPressed: () => context.pushNamed('daily-settings'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: plan.when(
        data: (value) => _DailyPlan(plan: value),
        loading: () => const Center(child: Text('Building today’s session…')),
        error: (error, _) => _DailyError(
          onRetry: () => ref.invalidate(dailySessionPlanProvider),
        ),
      ),
    );
  }
}

class _DailyPlan extends StatelessWidget {
  final DailySessionPlan plan;

  const _DailyPlan({required this.plan});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (plan.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.task_alt, size: 48, color: scheme.primary),
              const SizedBox(height: 16),
              Text(
                'You’re caught up',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Explore a concept to keep building your mental operations library.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ABSTRA DAILY',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Train for transfer',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          Text(
                            '${plan.items.length} activities',
                            style: TextStyle(color: scheme.onPrimaryContainer),
                          ),
                          Text(
                            'About ${plan.estimatedMinutes} minutes',
                            style: TextStyle(color: scheme.onPrimaryContainer),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: DailyActivityKind.values
                            .where((kind) => plan.count(kind) > 0)
                            .map((kind) => _SummaryChip(
                                  kind: kind,
                                  count: plan.count(kind),
                                ))
                            .toList(growable: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Today’s route',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...plan.items.indexed.map((entry) {
                  final index = entry.$1;
                  final item = entry.$2;
                  return _ActivityCard(index: index, item: item);
                }),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.pushNamed('daily-practice'),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Begin daily session'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final DailyActivityKind kind;
  final int count;

  const _SummaryChip({required this.kind, required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _countLabel(kind, count),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final int index;
  final DailySessionItem item;

  const _ActivityCard({required this.index, required this.item});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final domain = item.exercise.domains.isEmpty
        ? 'General'
        : _label(item.exercise.domains.first);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              foregroundColor: scheme.onSecondaryContainer,
              child: Text('${index + 1}'),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _kindLabel(item.kind),
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$domain · ${item.concept.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyError extends StatelessWidget {
  final VoidCallback onRetry;

  const _DailyError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Today’s session could not be built.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

String _countLabel(DailyActivityKind kind, int count) {
  final noun = switch (kind) {
    DailyActivityKind.newConcept => 'new concept',
    DailyActivityKind.review => 'scheduled review',
    DailyActivityKind.transfer => 'transfer problem',
    DailyActivityKind.contrast => 'contrast problem',
    DailyActivityKind.synthesis => 'synthesis challenge',
  };
  return '$count $noun${count == 1 ? '' : 's'}';
}

String _kindLabel(DailyActivityKind kind) => switch (kind) {
      DailyActivityKind.newConcept => 'New concept',
      DailyActivityKind.review => 'Scheduled review',
      DailyActivityKind.transfer => 'Transfer',
      DailyActivityKind.contrast => 'Contrast',
      DailyActivityKind.synthesis => 'Synthesis',
    };

String _label(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
