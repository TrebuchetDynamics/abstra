import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'learning_analytics.dart';
import 'learning_analytics_providers.dart';

class LearningAnalyticsScreen extends ConsumerWidget {
  const LearningAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(learningAnalyticsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics',
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: analytics.when(
        data: (stats) => stats.hasLearningData
            ? _AnalyticsDashboard(stats: stats)
            : _EmptyAnalytics(totalConcepts: stats.totalConcepts),
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: const Text('Calculating your learning analytics…'),
          ),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.query_stats_outlined, size: 48),
                const SizedBox(height: 12),
                const Text('Analytics could not be loaded.'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(learningAnalyticsProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnalyticsDashboard extends StatelessWidget {
  final LearningAnalyticsSnapshot stats;
  const _AnalyticsDashboard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewport) {
        final horizontalPadding = viewport.maxWidth >= 900 ? 32.0 : 16.0;
        final contentWidth =
            mathMin(viewport.maxWidth - horizontalPadding * 2, 1080);
        final metricColumns = contentWidth >= 760 ? 4 : 2;
        final metricWidth =
            (contentWidth - (metricColumns - 1) * 12) / metricColumns;
        return SingleChildScrollView(
          padding:
              EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'LEARNING ANALYTICS',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your mental operations',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Local learning history only. See what transfers, what is due, and where to focus next.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 20),
                  _ProgressHero(stats: stats),
                  const SizedBox(height: 20),
                  Wrap(
                    key: const Key('analytics-metric-grid'),
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.visibility_outlined,
                        label: 'Encountered',
                        value:
                            '${stats.conceptsEncountered} of ${stats.totalConcepts}',
                        supporting: 'concepts explored',
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.workspace_premium_outlined,
                        label: 'Mastered',
                        value: stats.conceptsMastered.toString(),
                        supporting: 'at 80%+ across skills',
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.schedule,
                        label: 'Reviews',
                        value: '${stats.reviewsDue} due',
                        supporting: '${stats.totalReviews} responses recorded',
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.trending_up,
                        label: 'Last 30 days',
                        value: stats.recentConceptsReviewed.toString(),
                        supporting: 'distinct concepts reviewed',
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    title: 'Learning quality',
                    subtitle:
                        'Accuracy alone is not enough; transfer and calibration matter.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _QualityCard(
                        width: metricWidth,
                        label: 'Accuracy',
                        value: _percent(stats.accuracy),
                        detail: 'all retrieval attempts',
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: 'Retention',
                        value: _percent(stats.retentionScore),
                        detail: 'current retrieval strength',
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: 'Discrimination',
                        value: _percent(stats.discriminationAccuracy),
                        detail: 'contrast accuracy',
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: 'Transfer',
                        value: _percent(stats.transferAccuracy),
                        detail: 'novel-domain accuracy',
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: 'Calibration error',
                        value: _percent(stats.calibrationError),
                        detail: 'lower is better',
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: 'Transfer gap',
                        value: _signedPoints(stats.transferGap),
                        detail: _transferGapDetail(stats.transferGap),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _SectionCard(
                    title: 'Abstraction radar',
                    subtitle: 'Mastery dimensions across encountered concepts.',
                    child: Column(
                      children: [
                        _ScoreBar(
                            label: 'Recognition',
                            value: stats.averageRecognition),
                        _ScoreBar(
                            label: 'Discrimination',
                            value: stats.averageDiscrimination),
                        _ScoreBar(
                            label: 'Application',
                            value: stats.averageApplication),
                        _ScoreBar(
                            label: 'Transfer', value: stats.averageTransfer),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Confidence calibration',
                    subtitle:
                        'Compare how certain you felt with how often you were right.',
                    child: stats.confidenceBuckets.isEmpty
                        ? const _InlineEmpty(
                            text:
                                'Confidence insights appear after rated responses.')
                        : Column(
                            children: stats.confidenceBuckets
                                .map(
                                    (bucket) => _CalibrationRow(bucket: bucket))
                                .toList(growable: false),
                          ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Domain strengths',
                    subtitle:
                        'Accuracy by scenario domain, not just subject labels.',
                    child: stats.domainPerformance.isEmpty
                        ? const _InlineEmpty(
                            text:
                                'Domain strengths appear after your first review.')
                        : Column(
                            children: stats.domainPerformance
                                .map((domain) => _DomainRow(domain: domain))
                                .toList(growable: false),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressHero extends StatelessWidget {
  final LearningAnalyticsSnapshot stats;
  const _ProgressHero({required this.stats});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = stats.totalConcepts == 0
        ? 0.0
        : stats.conceptsEncountered / stats.totalConcepts;
    return Semantics(
      label: 'Curriculum progress, ${stats.conceptsEncountered} of '
          '${stats.totalConcepts} concepts encountered',
      child: Card(
        margin: EdgeInsets.zero,
        color: scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Curriculum progress',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  Text(
                    '${stats.conceptsEncountered} / ${stats.totalConcepts}',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: progress, minHeight: 10),
              const SizedBox(height: 10),
              Text(
                '${stats.conceptsMastered} mastered · ${stats.reviewsDue} due',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final double width;
  final IconData icon;
  final String label;
  final String value;
  final String supporting;
  const _MetricCard({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.supporting,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(supporting, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _QualityCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final String detail;
  const _QualityCard(
      {required this.width,
      required this.label,
      required this.value,
      required this.detail});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(detail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionHeading({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(subtitle,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      );
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  const _SectionCard(
      {required this.title, required this.subtitle, required this.child});
  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeading(title: title, subtitle: subtitle),
              const SizedBox(height: 18),
              child,
            ],
          ),
        ),
      );
}

class _ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  const _ScoreBar({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label mastery ${_percent(value)}',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(label)),
                Text(_percent(value))
              ]),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: value, minHeight: 8),
            ],
          ),
        ),
      );
}

class _CalibrationRow extends StatelessWidget {
  final ConfidenceBucket bucket;
  const _CalibrationRow({required this.bucket});
  @override
  Widget build(BuildContext context) {
    final stated = _percent(bucket.statedConfidence);
    final actual = _percent(bucket.actualAccuracy);
    return Semantics(
      label: '$stated confidence, $actual correct, ${bucket.attempts} attempts',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            SizedBox(
                width: 52,
                child: Text(stated,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            Expanded(
                child: LinearProgressIndicator(
                    value: bucket.actualAccuracy, minHeight: 8)),
            const SizedBox(width: 12),
            Text('$actual actual'),
          ],
        ),
      ),
    );
  }
}

class _DomainRow extends StatelessWidget {
  final DomainPerformance domain;
  const _DomainRow({required this.domain});
  @override
  Widget build(BuildContext context) {
    final label = _humanize(domain.domain);
    return Semantics(
      label: '$label, ${_percent(domain.accuracy)} accuracy over '
          '${domain.attempts} attempts',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('${_percent(domain.accuracy)} · ${domain.attempts}'),
            ]),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: domain.accuracy, minHeight: 8),
          ],
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  final String text;
  const _InlineEmpty({required this.text});
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant));
}

class _EmptyAnalytics extends StatelessWidget {
  final int totalConcepts;
  const _EmptyAnalytics({required this.totalConcepts});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Icon(Icons.insights_outlined,
                    size: 64, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 20),
                Text('Your analytics will grow with every review',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(
                  totalConcepts == 0
                      ? 'Install a content pack, then start retrieving ideas across domains.'
                      : 'Practice a concept to reveal retention, calibration, transfer, and domain strengths.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.goNamed('daily'),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Plan today’s session'),
                ),
              ],
            ),
          ),
        ),
      );
}

String _percent(double value) => '${(value * 100).round()}%';
String _signedPoints(double value) {
  final points = (value * 100).round();
  return '${points > 0 ? '+' : ''}$points pts';
}

String _transferGapDetail(double value) {
  if (value.abs() < 0.005) return 'same and novel domains align';
  return value > 0 ? 'same-domain advantage' : 'novel-domain advantage';
}

String _humanize(String value) => value
    .split('_')
    .where((part) => part.isNotEmpty)
    .map((part) => part[0].toUpperCase() + part.substring(1))
    .join(' ');
double mathMin(double a, double b) => a < b ? a : b;
