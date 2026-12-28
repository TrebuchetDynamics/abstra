import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../core/models/concept_relationship.dart';
import 'knowledge_graph_model.dart';
import 'knowledge_graph_providers.dart';

enum _GraphMode { graph, list }

class KnowledgeGraphScreen extends ConsumerStatefulWidget {
  const KnowledgeGraphScreen({super.key});

  @override
  ConsumerState<KnowledgeGraphScreen> createState() =>
      _KnowledgeGraphScreenState();
}

class _KnowledgeGraphScreenState extends ConsumerState<KnowledgeGraphScreen> {
  final _transform = TransformationController();
  KnowledgeNodeStatus? _status;
  String? _domain;
  _GraphMode _mode = _GraphMode.graph;
  double _zoom = 1;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _setZoom(double value) {
    _zoom = value.clamp(0.5, 2.5);
    _transform.value = Matrix4.diagonal3Values(_zoom, _zoom, 1);
  }

  @override
  Widget build(BuildContext context) {
    final graph = ref.watch(knowledgeGraphProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.knowledgeGraph,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: graph.when(
        data: (value) => _content(context, value),
        loading: () => Center(
          child: Semantics(
              liveRegion: true, child: Text(context.l10n.graphLoading)),
        ),
        error: (error, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(knowledgeGraphProvider),
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.retryGraph),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, KnowledgeGraphData source) {
    final graph = source.filtered(status: _status, domain: _domain);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.5),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _displayOptions(context, source),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(context.l10n.all),
                        selected: _status == null,
                        onSelected: (_) => setState(() => _status = null),
                      ),
                      const SizedBox(width: 8),
                      ...KnowledgeNodeStatus.values.map(
                        (status) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(_filterLabel(context, status)),
                            selected: _status == status,
                            onSelected: (_) => setState(() => _status = status),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.graphEyebrow,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.graphCount(
                      graph.nodes.length, graph.relationships.length),
                  key: const Key('graph-count'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (source.relationships.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: source.relationships
                        .map((relationship) => relationship.type)
                        .toSet()
                        .map((type) => _EdgeLegend(type: type))
                        .toList(growable: false),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: graph.nodes.isEmpty
              ? const _EmptyGraph()
              : _mode == _GraphMode.list
                  ? _KnowledgeGraphList(graph: graph)
                  : _InteractiveKnowledgeGraph(
                      graph: graph,
                      transformationController: _transform,
                      onZoomIn: () => setState(() => _setZoom(_zoom + 0.2)),
                      onZoomOut: () => setState(() => _setZoom(_zoom - 0.2)),
                      onReset: () => setState(() => _setZoom(1)),
                    ),
        ),
      ],
    );
  }

  Widget _displayOptions(BuildContext context, KnowledgeGraphData source) {
    final compact = MediaQuery.sizeOf(context).width < 540 ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    final domain = DropdownButton<String?>(
      value: _domain,
      itemHeight: null,
      isExpanded: true,
      hint: Text(context.l10n.allDomains),
      items: [
        DropdownMenuItem<String?>(
            value: null, child: Text(context.l10n.allDomains)),
        ...source.domains.map(
          (domain) => DropdownMenuItem<String?>(
            value: domain,
            child: Text(context.l10n.domainLabel(domain)),
          ),
        ),
      ],
      onChanged: (value) => setState(() => _domain = value),
    );
    final mode = SegmentedButton<_GraphMode>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: _GraphMode.graph,
          icon: compact ? null : const Icon(Icons.hub_outlined),
          label: Text(context.l10n.graph),
        ),
        ButtonSegment(
          value: _GraphMode.list,
          icon: compact ? null : const Icon(Icons.view_list_outlined),
          label: Text(context.l10n.list),
        ),
      ],
      selected: {_mode},
      onSelectionChanged: (selection) =>
          setState(() => _mode = selection.first),
    );
    return compact
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            mode,
            const SizedBox(height: 8),
            domain,
          ])
        : Row(children: [
            Expanded(child: domain),
            const SizedBox(width: 12),
            mode,
          ]);
  }
}

class _InteractiveKnowledgeGraph extends StatelessWidget {
  final KnowledgeGraphData graph;
  final TransformationController transformationController;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  const _InteractiveKnowledgeGraph({
    required this.graph,
    required this.transformationController,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final layout =
        _GraphLayout.create(graph.nodes, MediaQuery.textScalerOf(context));
    return Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            transformationController: transformationController,
            constrained: false,
            minScale: 0.5,
            maxScale: 2.5,
            boundaryMargin: const EdgeInsets.all(160),
            child: SizedBox(
              width: layout.size.width,
              height: layout.size.height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _EdgePainter(
                        layout: layout,
                        relationships: graph.relationships,
                        fallback: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                  ...graph.nodes.map(
                    (node) => Positioned(
                      left: layout.positions[node.concept.id]!.dx,
                      top: layout.positions[node.concept.id]!.dy,
                      width: layout.nodeSize.width,
                      height: layout.nodeSize.height,
                      child: _GraphNodeCard(node: node),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                IconButton(
                    tooltip: context.l10n.zoomIn,
                    onPressed: onZoomIn,
                    icon: const Icon(Icons.add)),
                IconButton(
                  tooltip: context.l10n.resetView,
                  onPressed: onReset,
                  icon: const Icon(Icons.center_focus_strong),
                ),
                IconButton(
                    tooltip: context.l10n.zoomOut,
                    onPressed: onZoomOut,
                    icon: const Icon(Icons.remove)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GraphNodeCard extends StatelessWidget {
  final KnowledgeGraphNode node;
  const _GraphNodeCard({required this.node});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = switch (node.status) {
      KnowledgeNodeStatus.unseen => scheme.surfaceContainerHighest,
      KnowledgeNodeStatus.learning => scheme.primaryContainer,
      KnowledgeNodeStatus.mastered => scheme.tertiaryContainer,
      KnowledgeNodeStatus.due => scheme.errorContainer,
    };
    final mastery = node.mastery?.overallPercentage;
    final status = _statusLabel(context, node.status);
    return Semantics(
      button: true,
      label: node.isLocked
          ? context.l10n.lockedNode(node.concept.name, status)
          : context.l10n.nameAndDetail(node.concept.name, status),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context
              .pushNamed('concept', pathParameters: {'id': node.concept.id}),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(_statusIcon(node.status), size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mastery == null
                            ? status
                            : context.l10n.statusAndMastery(status, mastery),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (node.isLocked)
                      Tooltip(
                        message: context.l10n.prerequisiteNotLearned,
                        child: const Icon(Icons.lock_outline, size: 18),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  node.concept.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KnowledgeGraphList extends StatelessWidget {
  final KnowledgeGraphData graph;
  const _KnowledgeGraphList({required this.graph});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const Key('knowledge-graph-list'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: graph.nodes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final node = graph.nodes[index];
        final mastery = node.mastery?.overallPercentage;
        final status = _statusLabel(context, node.status);
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            minTileHeight: 72,
            leading: Icon(_statusIcon(node.status)),
            title: Text(node.concept.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mastery == null
                    ? status
                    : context.l10n.statusAndMastery(status, mastery)),
                if (node.isLocked) Text(context.l10n.prerequisiteNeeded),
                Text(node.concept.summary),
              ],
            ),
            isThreeLine: true,
            trailing: node.isLocked
                ? const Icon(Icons.lock_outline)
                : const Icon(Icons.chevron_right),
            onTap: () => context
                .pushNamed('concept', pathParameters: {'id': node.concept.id}),
          ),
        );
      },
    );
  }
}

class _EdgeLegend extends StatelessWidget {
  final ConceptRelationshipType type;
  const _EdgeLegend({required this.type});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 20,
            height: 3,
            color: _edgeColor(type, Theme.of(context).colorScheme)),
        const SizedBox(width: 5),
        Flexible(
            child: Text(context.l10n.relationship(type),
                style: Theme.of(context).textTheme.labelSmall)),
      ],
    );
  }
}

class _EmptyGraph extends StatelessWidget {
  const _EmptyGraph();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(context.l10n.graphEmpty, textAlign: TextAlign.center),
      ),
    );
  }
}

class _GraphLayout {
  final Size nodeSize;
  static const horizontalGap = 100.0;
  static const verticalGap = 80.0;
  static const inset = 60.0;
  final Size size;
  final Map<String, Offset> positions;
  const _GraphLayout(
      {required this.size, required this.positions, required this.nodeSize});

  factory _GraphLayout.create(
      List<KnowledgeGraphNode> nodes, TextScaler scaler) {
    final scale = math.max(1.0, scaler.scale(16) / 16);
    final nodeWidth = 200.0 * math.min(1.5, scale);
    final nodeHeight = 124.0 * scale;
    final columns = math.min(3, math.max(1, math.sqrt(nodes.length).ceil()));
    final rows = (nodes.length / columns).ceil();
    final positions = <String, Offset>{};
    for (var index = 0; index < nodes.length; index++) {
      final column = index % columns;
      final row = index ~/ columns;
      positions[nodes[index].concept.id] = Offset(
        inset + column * (nodeWidth + horizontalGap),
        inset + row * (nodeHeight + verticalGap),
      );
    }
    return _GraphLayout(
      nodeSize: Size(nodeWidth, nodeHeight),
      size: Size(
        inset * 2 + columns * nodeWidth + (columns - 1) * horizontalGap,
        inset * 2 + rows * nodeHeight + math.max(0, rows - 1) * verticalGap,
      ),
      positions: positions,
    );
  }
}

class _EdgePainter extends CustomPainter {
  final _GraphLayout layout;
  final List<ConceptRelationship> relationships;
  final Color fallback;
  const _EdgePainter(
      {required this.layout,
      required this.relationships,
      required this.fallback});

  @override
  void paint(Canvas canvas, Size size) {
    for (final relationship in relationships) {
      final from = layout.positions[relationship.sourceConceptId];
      final to = layout.positions[relationship.targetConceptId];
      if (from == null || to == null) continue;
      final source = layout.nodeSize.center(from);
      final target = layout.nodeSize.center(to);
      canvas.drawLine(
        source,
        target,
        Paint()
          ..color = _edgeColorRaw(relationship.type, fallback)
          ..strokeWidth =
              relationship.type == ConceptRelationshipType.requires ? 3 : 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EdgePainter oldDelegate) {
    return oldDelegate.layout != layout ||
        oldDelegate.relationships != relationships ||
        oldDelegate.fallback != fallback;
  }
}

Color _edgeColor(ConceptRelationshipType type, ColorScheme scheme) =>
    switch (type) {
      ConceptRelationshipType.requires => scheme.primary,
      ConceptRelationshipType.contrastsWith ||
      ConceptRelationshipType.oftenConfusedWith =>
        scheme.error,
      ConceptRelationshipType.causes => scheme.tertiary,
      _ => scheme.outline,
    };

Color _edgeColorRaw(ConceptRelationshipType type, Color fallback) =>
    switch (type) {
      ConceptRelationshipType.requires => const Color(0xFF315DA8),
      ConceptRelationshipType.contrastsWith ||
      ConceptRelationshipType.oftenConfusedWith =>
        const Color(0xFFA33D47),
      ConceptRelationshipType.causes => const Color(0xFF6B4FA1),
      _ => fallback,
    };

String _filterLabel(BuildContext context, KnowledgeNodeStatus status) =>
    switch (status) {
      KnowledgeNodeStatus.unseen => context.l10n.unseen,
      KnowledgeNodeStatus.learning => context.l10n.learning,
      KnowledgeNodeStatus.mastered => context.l10n.mastered,
      KnowledgeNodeStatus.due => context.l10n.due,
    };
String _statusLabel(BuildContext context, KnowledgeNodeStatus status) =>
    switch (status) {
      KnowledgeNodeStatus.unseen => context.l10n.notSeen,
      KnowledgeNodeStatus.learning => context.l10n.learning,
      KnowledgeNodeStatus.mastered => context.l10n.mastered,
      KnowledgeNodeStatus.due => context.l10n.reviewDue,
    };
IconData _statusIcon(KnowledgeNodeStatus status) => switch (status) {
      KnowledgeNodeStatus.unseen => Icons.radio_button_unchecked,
      KnowledgeNodeStatus.learning => Icons.timelapse,
      KnowledgeNodeStatus.mastered => Icons.check_circle_outline,
      KnowledgeNodeStatus.due => Icons.schedule,
    };
