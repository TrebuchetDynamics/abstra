import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/concept.dart';
import '../../core/models/concept_relationship.dart';
import '../../core/models/concept_mastery.dart';
import '../../core/repositories/learning_providers.dart';

class ConceptPage extends ConsumerWidget {
  final String conceptId;

  const ConceptPage({
    super.key,
    required this.conceptId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final concept = ref.watch(conceptProvider(conceptId));
    final exercises = ref.watch(exercisesForConceptProvider(conceptId));
    final connections = ref.watch(connectedConceptsProvider(conceptId));
    final mastery = ref.watch(conceptMasteryProvider(conceptId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Concept'),
      ),
      body: concept.when(
        data: (value) {
          if (value == null) return const _ConceptNotFound();
          return _ConceptContent(
            concept: value,
            exerciseCount: exercises.valueOrNull?.length,
            connections: connections,
            mastery: mastery,
            onRetryConnections: () =>
                ref.invalidate(connectedConceptsProvider(conceptId)),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ConceptLoadError(
          onRetry: () => ref.invalidate(conceptProvider(conceptId)),
        ),
      ),
    );
  }
}

class _ConceptContent extends StatelessWidget {
  final Concept concept;
  final int? exerciseCount;
  final AsyncValue<List<ConnectedConcept>> connections;
  final AsyncValue<ConceptMastery?> mastery;
  final VoidCallback onRetryConnections;

  const _ConceptContent({
    required this.concept,
    required this.exerciseCount,
    required this.connections,
    required this.mastery,
    required this.onRetryConnections,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Pill(
                            label: 'Level ${concept.difficulty}',
                            foreground: scheme.onPrimaryContainer,
                            background: scheme.primary.withValues(alpha: 0.12),
                          ),
                          _MasteryPill(mastery: mastery),
                          ...concept.domains.map(
                            (domain) => _Pill(
                              label: _label(domain),
                              foreground: scheme.onPrimaryContainer,
                              background:
                                  scheme.primary.withValues(alpha: 0.12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        concept.name,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: scheme.onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'ONE-LINE HANDLE',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: scheme.onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        concept.summary,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  height: 1.55,
                                  color: scheme.onPrimaryContainer,
                                ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _MasteryOverview(mastery: mastery),
                if (concept.intuition.isNotEmpty)
                  _Section(
                    label: 'INTUITION',
                    icon: Icons.lightbulb_outline_rounded,
                    child: Text(concept.intuition),
                  ),
                if (concept.canonicalExample.isNotEmpty)
                  _Section(
                    label: 'CANONICAL EXAMPLE',
                    icon: Icons.place_outlined,
                    child: Text(concept.canonicalExample),
                  ),
                if (concept.whyItHappens.isNotEmpty)
                  _Section(
                    label: 'WHY IT HAPPENS',
                    icon: Icons.settings_suggest_outlined,
                    child: Text(concept.whyItHappens),
                  ),
                if (concept.commonMistake.isNotEmpty)
                  _Section(
                    label: 'COMMON MISTAKE',
                    icon: Icons.warning_amber_rounded,
                    accent: scheme.error,
                    child: Text(concept.commonMistake),
                  ),
                _Section(
                  label: 'CONNECTED CONCEPTS',
                  icon: Icons.account_tree_outlined,
                  child: _ConnectedConcepts(
                    connections: connections,
                    onRetry: onRetryConnections,
                  ),
                ),
                if (concept.applications.isNotEmpty)
                  _Section(
                    label: 'APPLICATIONS',
                    icon: Icons.explore_outlined,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: concept.applications
                          .map(
                            (application) => Chip(
                              label: Text(_label(application)),
                              avatar: const Icon(
                                Icons.north_east_rounded,
                                size: 16,
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ),
                const SizedBox(height: 4),
                FilledButton.icon(
                  onPressed: exerciseCount == null || exerciseCount == 0
                      ? null
                      : () => context.pushNamed(
                            'practice',
                            pathParameters: {'conceptId': concept.id},
                          ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(_practiceLabel(exerciseCount)),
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

class _MasteryPill extends StatelessWidget {
  final AsyncValue<ConceptMastery?> mastery;

  const _MasteryPill({required this.mastery});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = mastery.when(
      data: (value) => value == null || value.exposureCount == 0
          ? 'New concept'
          : 'Mastery ${value.overallPercentage}%',
      loading: () => 'Loading mastery',
      error: (error, _) => 'Mastery unavailable',
    );
    return _Pill(
      label: label,
      foreground: scheme.onPrimaryContainer,
      background: scheme.primary.withValues(alpha: 0.12),
    );
  }
}

class _MasteryOverview extends StatelessWidget {
  final AsyncValue<ConceptMastery?> mastery;

  const _MasteryOverview({required this.mastery});

  @override
  Widget build(BuildContext context) {
    return mastery.when(
      data: (value) {
        if (value == null || value.exposureCount == 0) {
          return const SizedBox.shrink();
        }
        return _Section(
          label: 'MASTERY',
          icon: Icons.insights_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MasteryDimension(
                label: 'Recognition',
                value: value.recognitionScore,
              ),
              _MasteryDimension(
                label: 'Discrimination',
                value: value.discriminationScore,
              ),
              _MasteryDimension(
                label: 'Application',
                value: value.applicationScore,
              ),
              _MasteryDimension(
                label: 'Transfer',
                value: value.transferScore,
              ),
              Text(
                '${value.exposureCount} reviews completed',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
    );
  }
}

class _MasteryDimension extends StatelessWidget {
  final String label;
  final double value;

  const _MasteryDimension({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final percentage = (value * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        label: '$label mastery, $percentage percent',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$label $percentage%',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: value,
              minHeight: 7,
              borderRadius: BorderRadius.circular(10),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectedConcepts extends StatelessWidget {
  final AsyncValue<List<ConnectedConcept>> connections;
  final VoidCallback onRetry;

  const _ConnectedConcepts({
    required this.connections,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return connections.when(
      data: (items) {
        if (items.isEmpty) {
          return const Text('No connected concepts are installed yet.');
        }
        return Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              _ConnectionTile(connection: items[index]),
              if (index != items.length - 1) const Divider(height: 1),
            ],
          ],
        );
      },
      loading: () => const Text('Loading connections…'),
      error: (error, _) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Try loading connections again'),
        ),
      ),
    );
  }
}

class _ConnectionTile extends StatelessWidget {
  final ConnectedConcept connection;

  const _ConnectionTile({required this.connection});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${connection.concept.name}, ${_relationshipLabel(connection)}',
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: 10,
          leading: CircleAvatar(
            child: Text(connection.concept.name.characters.first),
          ),
          title: Text(
            connection.concept.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(_relationshipLabel(connection)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.pushNamed(
            'concept',
            pathParameters: {'id': connection.concept.id},
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String label;
  final IconData icon;
  final Widget child;
  final Color? accent;

  const _Section({
    required this.label,
    required this.icon,
    required this.child,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = accent ?? scheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Icon(icon, size: 20, color: color),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: color,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DefaultTextStyle.merge(
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 16,
                height: 1.55,
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;

  const _Pill({
    required this.label,
    required this.foreground,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ConceptNotFound extends StatelessWidget {
  const _ConceptNotFound();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('This concept is not installed.'));
  }
}

class _ConceptLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _ConceptLoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Try loading this concept again'),
      ),
    );
  }
}

String _relationshipLabel(ConnectedConcept connection) {
  final outgoing = connection.isOutgoing;
  return switch (connection.relationship.type) {
    ConceptRelationshipType.requires => outgoing ? 'Requires' : 'Required by',
    ConceptRelationshipType.relatedTo => 'Related to',
    ConceptRelationshipType.contrastsWith => 'Contrasts with',
    ConceptRelationshipType.specialCaseOf =>
      outgoing ? 'Special case of' : 'Has special case',
    ConceptRelationshipType.generalizes =>
      outgoing ? 'Generalizes' : 'Generalized by',
    ConceptRelationshipType.causes =>
      outgoing ? 'Can cause' : 'Can be caused by',
    ConceptRelationshipType.measuredBy => outgoing ? 'Measured by' : 'Measures',
    ConceptRelationshipType.applicationOf =>
      outgoing ? 'Application of' : 'Has application',
    ConceptRelationshipType.oftenConfusedWith => 'Often confused with',
  };
}

String _practiceLabel(int? count) {
  if (count == null) return 'Loading practice';
  return 'Practice · $count exercise${count == 1 ? '' : 's'}';
}

String _label(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
