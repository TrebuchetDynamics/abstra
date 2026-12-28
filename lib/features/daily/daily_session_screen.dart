import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

import 'daily_session_planner.dart';
import 'daily_session_providers.dart';

class DailySessionScreen extends ConsumerWidget {
  const DailySessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(dailySessionPlanProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.dailySession),
        actions: [
          IconButton(
            tooltip: context.l10n.configureSession,
            onPressed: () => context.pushNamed('daily-settings'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: plan.when(
        data: (value) => _DailyPlan(plan: value),
        loading: () => Center(child: Text(context.l10n.buildingSession)),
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
                context.l10n.caughtUp,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.caughtUpBody,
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
                        context.l10n.dailyEyebrow,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.l10n.trainTransfer,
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
                            context.l10n.activities(plan.items.length),
                            style: TextStyle(color: scheme.onPrimaryContainer),
                          ),
                          Text(
                            context.l10n
                                .estimatedMinutes(plan.estimatedMinutes),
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
                  context.l10n.dailyRoute,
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
                  label: Text(context.l10n.beginSession),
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
        switch (kind) {
          DailyActivityKind.newConcept => context.l10n.newConceptCount(count),
          DailyActivityKind.review => context.l10n.scheduledReviewCount(count),
          DailyActivityKind.transfer => context.l10n.transferCount(count),
          DailyActivityKind.contrast => context.l10n.contrastCount(count),
          DailyActivityKind.synthesis => context.l10n.synthesisCount(count),
        },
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
        ? context.l10n.general
        : context.l10n.domainLabel(item.exercise.domains.first);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              foregroundColor: scheme.onSecondaryContainer,
              child: Text((index + 1).toString()),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    switch (item.kind) {
                      DailyActivityKind.newConcept => context.l10n.newConcept,
                      DailyActivityKind.review => context.l10n.scheduledReview,
                      DailyActivityKind.transfer => context.l10n.transfer,
                      DailyActivityKind.contrast => context.l10n.contrast,
                      DailyActivityKind.synthesis => context.l10n.synthesis,
                    },
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.l10n.domainWithConcept(domain, item.concept.name),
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
            Text(context.l10n.sessionError),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: Text(context.l10n.retry)),
          ],
        ),
      ),
    );
  }
}
