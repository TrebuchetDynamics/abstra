import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
        title: const Text('Knowledge graph',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: graph.when(
        data: (value) => _content(context, value),
        loading: () => Center(
          child: Semantics(
              liveRegion: true, child: const Text('Loading knowledge graph…')),
        ),
        error: (error, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(knowledgeGraphProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Try loading graph again'),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KNOWLEDGE GRAPH',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                _countLabel(graph),
                key: const Key('graph-count'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _status == null,
                      onSelected: (_) => setState(() => _status = null),
                    ),
                    const SizedBox(width: 8),
                    ...KnowledgeNodeStatus.values.map(
                      (status) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_filterLabel(status)),
                          selected: _status == status,
                          onSelected: (_) => setState(() => _status = status),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String?>(
                      value: _domain,
                      isExpanded: true,
                      hint: const Text('All domains'),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('All domains')),
                        ...source.domains.map(
                          (domain) => DropdownMenuItem<String?>(
                            value: domain,
                            child: Text(_label(domain)),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() => _domain = value),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SegmentedButton<_GraphMode>(
                    segments: const [
                      ButtonSegment(
                        value: _GraphMode.graph,
                        icon: Icon(Icons.hub_outlined),
                        label: Text('Graph'),
                      ),
                      ButtonSegment(
                        value: _GraphMode.list,
                        icon: Icon(Icons.view_list_outlined),
                        label: Text('List'),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selection) =>
                        setState(() => _mode = selection.first),
                  ),
                ],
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
    final layout = _GraphLayout.create(graph.nodes);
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
                        positions: layout.positions,
                        relationships: graph.relationships,
                        fallback: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                  ...graph.nodes.map(
                    (node) => Positioned(
                      left: layout.positions[node.concept.id]!.dx,
                      top: layout.positions[node.concept.id]!.dy,
                      width: _GraphLayout.nodeWidth,
                      height: _GraphLayout.nodeHeight,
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
                    tooltip: 'Zoom in',
                    onPressed: onZoomIn,
                    icon: const Icon(Icons.add)),
                IconButton(
                  tooltip: 'Reset view',
                  onPressed: onReset,
                  icon: const Icon(Icons.center_focus_strong),
                ),
                IconButton(
                    tooltip: 'Zoom out',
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
    final status = _statusLabel(node.status);
    return Semantics(
      button: true,
      label: '${node.concept.name}, $status${node.isLocked ? ', locked' : ''}',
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
                        mastery == null ? status : '$status · $mastery%',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (node.isLocked)
                      const Tooltip(
                        message: 'Prerequisite not yet learned',
                        child: Icon(Icons.lock_outline, size: 18),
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
        final metadata = [
          _statusLabel(node.status),
          if (mastery != null) '$mastery% mastery',
          if (node.isLocked) 'Prerequisite needed',
        ].join(' · ');
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            minTileHeight: 72,
            leading: Icon(_statusIcon(node.status)),
            title: Text(node.concept.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('$metadata\n${node.concept.summary}'),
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
        Text(type.storageValue, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _EmptyGraph extends StatelessWidget {
  const _EmptyGraph();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('No concepts match these filters.',
            textAlign: TextAlign.center),
      ),
    );
  }
}

class _GraphLayout {
  static const nodeWidth = 200.0;
  static const nodeHeight = 124.0;
  static const horizontalGap = 100.0;
  static const verticalGap = 80.0;
  static const inset = 60.0;
  final Size size;
  final Map<String, Offset> positions;
  const _GraphLayout({required this.size, required this.positions});

  factory _GraphLayout.create(List<KnowledgeGraphNode> nodes) {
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
      size: Size(
        inset * 2 + columns * nodeWidth + (columns - 1) * horizontalGap,
        inset * 2 + rows * nodeHeight + math.max(0, rows - 1) * verticalGap,
      ),
      positions: positions,
    );
  }
}

class _EdgePainter extends CustomPainter {
  final Map<String, Offset> positions;
  final List<ConceptRelationship> relationships;
  final Color fallback;
  const _EdgePainter(
      {required this.positions,
      required this.relationships,
      required this.fallback});

  @override
  void paint(Canvas canvas, Size size) {
    for (final relationship in relationships) {
      final from = positions[relationship.sourceConceptId];
      final to = positions[relationship.targetConceptId];
      if (from == null || to == null) continue;
      final source = from +
          const Offset(_GraphLayout.nodeWidth / 2, _GraphLayout.nodeHeight / 2);
      final target = to +
          const Offset(_GraphLayout.nodeWidth / 2, _GraphLayout.nodeHeight / 2);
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
    return oldDelegate.positions != positions ||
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

String _countLabel(KnowledgeGraphData graph) {
  final concepts = graph.nodes.length == 1 ? 'concept' : 'concepts';
  final edges = graph.relationships.length == 1 ? 'connection' : 'connections';
  return '${graph.nodes.length} $concepts · ${graph.relationships.length} $edges';
}

String _filterLabel(KnowledgeNodeStatus status) => switch (status) {
      KnowledgeNodeStatus.unseen => 'Unseen',
      KnowledgeNodeStatus.learning => 'Learning',
      KnowledgeNodeStatus.mastered => 'Mastered',
      KnowledgeNodeStatus.due => 'Due',
    };
String _statusLabel(KnowledgeNodeStatus status) => switch (status) {
      KnowledgeNodeStatus.unseen => 'Not seen',
      KnowledgeNodeStatus.learning => 'Learning',
      KnowledgeNodeStatus.mastered => 'Mastered',
      KnowledgeNodeStatus.due => 'Review due',
    };
IconData _statusIcon(KnowledgeNodeStatus status) => switch (status) {
      KnowledgeNodeStatus.unseen => Icons.radio_button_unchecked,
      KnowledgeNodeStatus.learning => Icons.timelapse,
      KnowledgeNodeStatus.mastered => Icons.check_circle_outline,
      KnowledgeNodeStatus.due => Icons.schedule,
    };
String _label(String value) => value
    .split('_')
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');
