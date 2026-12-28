import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

import 'skill_tree_model.dart';
import 'skill_tree_providers.dart';

class SkillTreeScreen extends ConsumerStatefulWidget {
  const SkillTreeScreen({super.key});

  @override
  ConsumerState<SkillTreeScreen> createState() => _SkillTreeScreenState();
}

class _SkillTreeScreenState extends ConsumerState<SkillTreeScreen> {
  String? _domain;

  @override
  Widget build(BuildContext context) {
    final tree = ref.watch(skillTreeProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.skills,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: tree.when(
        data: (value) => _SkillTreeContent(
          source: value,
          selectedDomain: _domain,
          onDomainChanged: (domain) => setState(() => _domain = domain),
        ),
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: Text(context.l10n.skillsLoading),
          ),
        ),
        error: (error, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(skillTreeProvider),
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.retrySkills),
          ),
        ),
      ),
    );
  }
}

class _SkillTreeContent extends StatelessWidget {
  final SkillTreeData source;
  final String? selectedDomain;
  final ValueChanged<String?> onDomainChanged;

  const _SkillTreeContent({
    required this.source,
    required this.selectedDomain,
    required this.onDomainChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tree = source.filtered(selectedDomain);
    if (source.nodes.isEmpty) return const _EmptySkills();
    return LayoutBuilder(
      builder: (context, viewport) {
        final horizontalPadding = viewport.maxWidth >= 900 ? 32.0 : 16.0;
        return SingleChildScrollView(
          padding:
              EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.skillTree,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    context.l10n.skillPath,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.skillPathBody,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _ProgressCard(tree: tree),
                  const SizedBox(height: 14),
                  if (tree.recommendedNode case final recommended?) ...[
                    _RecommendationCard(node: recommended),
                    const SizedBox(height: 18),
                  ],
                  Row(
                    children: [
                      const Icon(Icons.filter_alt_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButton<String?>(
                          value: selectedDomain,
                          itemHeight: null,
                          isExpanded: true,
                          hint: Text(context.l10n.allDomains),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(context.l10n.allDomains),
                            ),
                            ...source.domains.map(
                              (domain) => DropdownMenuItem<String?>(
                                value: domain,
                                child: Text(context.l10n.domainLabel(domain)),
                              ),
                            ),
                          ],
                          onChanged: onDomainChanged,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (tree.nodes.isEmpty)
                    const _NoDomainSkills()
                  else
                    ...tree.levels.indexed.expand((entry) {
                      final (position, level) = entry;
                      return [
                        _SkillLevel(
                          key: Key('skill-tree-level-${level.index}'),
                          level: level,
                          tree: source,
                        ),
                        if (position < tree.levels.length - 1)
                          const _LevelConnector(),
                      ];
                    }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final SkillTreeData tree;
  const _ProgressCard({required this.tree});

  @override
  Widget build(BuildContext context) {
    final progress =
        tree.nodes.isEmpty ? 0.0 : tree.masteredCount / tree.nodes.length;
    return Semantics(
      label: context.l10n
          .skillProgressSemantics(tree.masteredCount, tree.nodes.length),
      child: Card(
        margin: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n
                          .skillProgress(tree.masteredCount, tree.nodes.length),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const Icon(Icons.route_outlined),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: progress, minHeight: 9),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final SkillTreeNode node;
  const _RecommendationCard({required this.node});

  @override
  Widget build(BuildContext context) {
    final action = node.status == SkillProgressStatus.due
        ? context.l10n.reviewNow
        : context.l10n.openSkill;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 20,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 560,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.recommendedNext,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    node.concept.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(_recommendationReason(context, node.status)),
                ],
              ),
            ),
            FilledButton.icon(
              key: const Key('recommended-skill-action'),
              onPressed: () => context.pushNamed(
                'concept',
                pathParameters: {'id': node.concept.id},
              ),
              icon: Icon(node.status == SkillProgressStatus.due
                  ? Icons.refresh
                  : Icons.arrow_forward),
              label: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillLevel extends StatelessWidget {
  final SkillTreeLevel level;
  final SkillTreeData tree;
  const _SkillLevel({super.key, required this.level, required this.tree});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          context.l10n.stage(level.index + 1),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth >= 700
                ? (constraints.maxWidth - 24) / 3
                : constraints.maxWidth;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: level.nodes
                  .map(
                    (node) => SizedBox(
                      width: cardWidth,
                      child: _SkillCard(node: node, tree: tree),
                    ),
                  )
                  .toList(growable: false),
            );
          },
        ),
      ],
    );
  }
}

class _SkillCard extends StatelessWidget {
  final SkillTreeNode node;
  final SkillTreeData tree;
  const _SkillCard({required this.node, required this.tree});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = switch (node.status) {
      SkillProgressStatus.mastered => scheme.tertiaryContainer,
      SkillProgressStatus.due => scheme.errorContainer,
      SkillProgressStatus.learning => scheme.primaryContainer,
      SkillProgressStatus.available => scheme.surfaceContainer,
      SkillProgressStatus.locked => scheme.surfaceContainerHighest,
    };
    final status = _nodeStatus(context, node, tree);
    return Semantics(
      button: true,
      label: context.l10n.nameAndDetail(node.concept.name, status),
      child: Card(
        margin: EdgeInsets.zero,
        color: background,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.pushNamed(
            'concept',
            pathParameters: {'id': node.concept.id},
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_statusIcon(node.status)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        node.concept.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        node.concept.summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (node.mastery != null) ...[
                        const SizedBox(height: 9),
                        LinearProgressIndicator(
                          value: node.mastery!.overallScore,
                          minHeight: 6,
                          semanticsLabel: context.l10n.overallMastery,
                          semanticsValue: context.l10n
                              .percent(node.mastery!.overallPercentage),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelConnector extends StatelessWidget {
  const _LevelConnector();
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 3,
          height: 28,
          margin: const EdgeInsets.symmetric(vertical: 8),
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      );
}

class _EmptySkills extends StatelessWidget {
  const _EmptySkills();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.skillsEmpty),
        ),
      );
}

class _NoDomainSkills extends StatelessWidget {
  const _NoDomainSkills();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(context.l10n.noDomainSkills, textAlign: TextAlign.center),
      );
}

String _nodeStatus(
    BuildContext context, SkillTreeNode node, SkillTreeData tree) {
  return switch (node.status) {
    SkillProgressStatus.mastered => context.l10n.mastered,
    SkillProgressStatus.due => context.l10n.reviewDue,
    SkillProgressStatus.learning => context.l10n.learning,
    SkillProgressStatus.available => context.l10n.readyToLearn,
    SkillProgressStatus.locked => context.l10n.needsPrerequisites(node
        .prerequisiteIds
        .map((id) => tree.node(id).concept.name)
        .join(', ')),
  };
}

String _recommendationReason(
        BuildContext context, SkillProgressStatus status) =>
    switch (status) {
      SkillProgressStatus.due => context.l10n.recommendDue,
      SkillProgressStatus.learning => context.l10n.recommendLearning,
      SkillProgressStatus.available => context.l10n.recommendReady,
      SkillProgressStatus.mastered => context.l10n.recommendMastered,
      SkillProgressStatus.locked => context.l10n.recommendLocked,
    };

IconData _statusIcon(SkillProgressStatus status) => switch (status) {
      SkillProgressStatus.mastered => Icons.check_circle_outline,
      SkillProgressStatus.due => Icons.schedule,
      SkillProgressStatus.learning => Icons.timelapse,
      SkillProgressStatus.available => Icons.play_circle_outline,
      SkillProgressStatus.locked => Icons.lock_outline,
    };
