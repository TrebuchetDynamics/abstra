import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

import '../gym/today_screen.dart';
import 'learning_analytics.dart';
import 'learning_analytics_providers.dart';

class LearningAnalyticsScreen extends ConsumerWidget {
  const LearningAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(learningAnalyticsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.gymProgress,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: analytics.when(
        data: (stats) => stats.hasLearningData
            ? _AnalyticsDashboard(stats: stats)
            : _EmptyAnalytics(totalConcepts: stats.totalConcepts),
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: Text(context.l10n.analyticsLoading),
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
                Text(context.l10n.analyticsError),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(learningAnalyticsProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.retry),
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
        final minCardWidth = MediaQuery.textScalerOf(context).scale(155);
        final metricColumns = (contentWidth / minCardWidth).floor().clamp(1, 4);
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
                  const ProgressLevels(),
                  Text(
                    context.l10n.analyticsEyebrow,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.analyticsTitle,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.analyticsBody,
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
                        label: context.l10n.encountered,
                        value: context.l10n.ofTotal(
                            stats.conceptsEncountered, stats.totalConcepts),
                        supporting: context.l10n.conceptsExplored,
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.workspace_premium_outlined,
                        label: context.l10n.mastered,
                        value: stats.conceptsMastered.toString(),
                        supporting: context.l10n.masteredThreshold,
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.schedule,
                        label: context.l10n.reviews,
                        value: context.l10n.dueReviews(stats.reviewsDue),
                        supporting:
                            context.l10n.recordedResponses(stats.totalReviews),
                      ),
                      _MetricCard(
                        width: metricWidth,
                        icon: Icons.trending_up,
                        label: context.l10n.lastMonth,
                        value: stats.recentConceptsReviewed.toString(),
                        supporting: context.l10n.distinctReviewed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _SectionHeading(
                    title: context.l10n.learningQuality,
                    subtitle: context.l10n.qualityBody,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.accuracy,
                        value: _percent(context, stats.accuracy),
                        detail: context.l10n.retrievalAttempts,
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.retention,
                        value: _percent(context, stats.retentionScore),
                        detail: context.l10n.retrievalStrength,
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.discrimination,
                        value: _percent(context, stats.discriminationAccuracy),
                        detail: context.l10n.contrastAccuracy,
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.transfer,
                        value: _percent(context, stats.transferAccuracy),
                        detail: context.l10n.novelAccuracy,
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.calibrationError,
                        value: _percent(context, stats.calibrationError),
                        detail: context.l10n.lowerBetter,
                      ),
                      _QualityCard(
                        width: metricWidth,
                        label: context.l10n.transferGap,
                        value: _signedPoints(context, stats.transferGap),
                        detail: _transferGapDetail(context, stats.transferGap),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  _SectionCard(
                    title: context.l10n.abstractionRadar,
                    subtitle: context.l10n.radarBody,
                    child: Column(
                      children: [
                        _ScoreBar(
                            label: context.l10n.recognition,
                            value: stats.averageRecognition),
                        _ScoreBar(
                            label: context.l10n.discrimination,
                            value: stats.averageDiscrimination),
                        _ScoreBar(
                            label: context.l10n.application,
                            value: stats.averageApplication),
                        _ScoreBar(
                            label: context.l10n.transfer,
                            value: stats.averageTransfer),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: context.l10n.calibration,
                    subtitle: context.l10n.calibrationBody,
                    child: stats.confidenceBuckets.isEmpty
                        ? _InlineEmpty(text: context.l10n.calibrationEmpty)
                        : Column(
                            children: stats.confidenceBuckets
                                .map(
                                    (bucket) => _CalibrationRow(bucket: bucket))
                                .toList(growable: false),
                          ),
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: context.l10n.domainStrengths,
                    subtitle: context.l10n.domainStrengthsBody,
                    child: stats.domainPerformance.isEmpty
                        ? _InlineEmpty(text: context.l10n.domainStrengthsEmpty)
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
      label: context.l10n
          .curriculumSemantics(stats.conceptsEncountered, stats.totalConcepts),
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
                    child: Text(context.l10n.curriculum,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  Text(
                    context.l10n.fraction(
                        stats.conceptsEncountered, stats.totalConcepts),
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
                context.l10n
                    .masteredAndDue(stats.conceptsMastered, stats.reviewsDue),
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
        label: context.l10n.skillMasterySemantics(label, (value * 100).round()),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(label)),
                Text(_percent(context, value))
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
    final stated = _percent(context, bucket.statedConfidence);
    final actual = _percent(context, bucket.actualAccuracy);
    return Semantics(
      label: context.l10n.calibrationSemantics(stated, actual, bucket.attempts),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(stated,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
            Expanded(
                child: LinearProgressIndicator(
                    value: bucket.actualAccuracy, minHeight: 8)),
            const SizedBox(width: 12),
            Flexible(child: Text(context.l10n.actualAccuracy(actual))),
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
    final label = context.l10n.domainLabel(domain.domain);
    return Semantics(
      label: context.l10n.domainSemantics(
          label, _percent(context, domain.accuracy), domain.attempts),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(context.l10n.domainResult(
                  _percent(context, domain.accuracy), domain.attempts)),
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
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                const ProgressLevels(),
                Icon(Icons.insights_outlined,
                    size: 64, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 20),
                Text(context.l10n.analyticsEmpty,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(
                  totalConcepts == 0
                      ? context.l10n.analyticsNoPack
                      : context.l10n.analyticsNoReviews,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => context.goNamed('library'),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(context.l10n.exploreConcepts),
                ),
              ],
            ),
          ),
        ),
      );
}

String _percent(BuildContext context, double value) =>
    context.l10n.percent((value * 100).round());

String _signedPoints(BuildContext context, double value) {
  final points = (value * 100).round();
  return points > 0
      ? context.l10n.positivePoints(points)
      : context.l10n.points(points);
}

String _transferGapDetail(BuildContext context, double value) {
  if (value.abs() < 0.005) return context.l10n.gapEqual;
  return value > 0 ? context.l10n.gapFamiliar : context.l10n.gapNew;
}

double mathMin(double a, double b) => a < b ? a : b;
