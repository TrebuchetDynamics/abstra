import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';

import 'universal_search_engine.dart';
import 'universal_search_providers.dart';

class UniversalSearchScreen extends ConsumerStatefulWidget {
  const UniversalSearchScreen({super.key});

  @override
  ConsumerState<UniversalSearchScreen> createState() =>
      _UniversalSearchScreenState();
}

class _UniversalSearchScreenState extends ConsumerState<UniversalSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.search,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    decoration: InputDecoration(
                      hintText: context.l10n.searchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: context.l10n.clearSearch,
                              onPressed: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _SearchBody(query: _query)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBody extends ConsumerWidget {
  final String query;

  const _SearchBody({required this.query});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (query.isEmpty) {
      return _SearchMessage(
        icon: Icons.manage_search_outlined,
        title: context.l10n.searchTitle,
        detail: context.l10n.searchBody,
      );
    }

    final request = (query: query, labels: context.l10n);
    final results = ref.watch(universalSearchProvider(request));
    return results.when(
      data: (items) => items.isEmpty
          ? _SearchMessage(
              icon: Icons.search_off_outlined,
              title: context.l10n.noMatches(query),
              detail: context.l10n.searchAdvice,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      context.l10n.searchResults(items.length),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  );
                }
                return _SearchResultCard(result: items[index - 1]);
              },
            ),
      loading: () => Center(
        child: Semantics(
          liveRegion: true,
          child: Text(context.l10n.searching),
        ),
      ),
      error: (error, _) => Center(
        child: OutlinedButton.icon(
          onPressed: () => ref.invalidate(universalSearchProvider(request)),
          icon: const Icon(Icons.refresh),
          label: Text(context.l10n.retrySearch),
        ),
      ),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final UniversalSearchResult result;

  const _SearchResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final exercise = result.exercise;
    final title = exercise?.prompt ?? result.concept.name;
    final typeLabel = switch (result.kind) {
      UniversalSearchResultKind.concept => context.l10n.concept,
      UniversalSearchResultKind.relatedConcept => context.l10n.relatedConcept,
      UniversalSearchResultKind.exercise =>
        context.l10n.exerciseResult(context.l10n.exerciseLabel(exercise!.type)),
    };
    final detail = exercise == null
        ? result.concept.summary
        : context.l10n.nameWithDomain(result.concept.name,
            exercise.domains.map(context.l10n.domainLabel).join(', '));
    final icon = switch (result.kind) {
      UniversalSearchResultKind.concept => Icons.lightbulb_outline,
      UniversalSearchResultKind.relatedConcept => Icons.account_tree_outlined,
      UniversalSearchResultKind.exercise => Icons.fitness_center_outlined,
    };

    return Semantics(
      button: true,
      label: context.l10n.nameAndDetail(typeLabel, title),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (exercise == null) {
              context.pushNamed(
                'concept',
                pathParameters: {'id': result.concept.id},
              );
            } else {
              context.pushNamed(
                'practice',
                pathParameters: {'conceptId': result.concept.id},
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        typeLabel,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _SearchMessage({
    required this.icon,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
