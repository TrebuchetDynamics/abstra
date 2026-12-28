import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'daily_session_planner.dart';
import 'daily_session_providers.dart';

import '../../l10n/l10n.dart';

class DailySessionSettingsScreen extends ConsumerStatefulWidget {
  const DailySessionSettingsScreen({super.key});

  @override
  ConsumerState<DailySessionSettingsScreen> createState() =>
      _DailySessionSettingsScreenState();
}

class _DailySessionSettingsScreenState
    extends ConsumerState<DailySessionSettingsScreen> {
  DailySessionConfig? _draft;
  bool _saving = false;

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || _saving) return;
    setState(() => _saving = true);
    try {
      final preferences =
          await ref.read(dailySessionPreferencesProvider.future);
      await preferences.save(draft);
      ref.invalidate(dailySessionConfigProvider);
      ref.invalidate(dailySessionPlanProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sessionUpdated)),
      );
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sessionSaveError)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedConfig = ref.watch(dailySessionConfigProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.sessionSettings),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? context.l10n.saving : context.l10n.save),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: savedConfig.when(
        data: (config) {
          _draft ??= config;
          return _SettingsEditor(
            config: _draft!,
            onChanged: (value) => setState(() => _draft = value),
            onRestoreDefaults: () =>
                setState(() => _draft = const DailySessionConfig()),
          );
        },
        loading: () => Center(
          child: Semantics(
            liveRegion: true,
            child: Text(context.l10n.loadingSettings),
          ),
        ),
        error: (error, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(dailySessionConfigProvider),
            icon: const Icon(Icons.refresh),
            label: Text(context.l10n.retry),
          ),
        ),
      ),
    );
  }
}

class _SettingsEditor extends StatelessWidget {
  final DailySessionConfig config;
  final ValueChanged<DailySessionConfig> onChanged;
  final VoidCallback onRestoreDefaults;

  const _SettingsEditor({
    required this.config,
    required this.onChanged,
    required this.onRestoreDefaults,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.sessionEditorTitle,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.sessionEditorBody,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                label: context.l10n.sessionSummary(
                    config.activityCount, config.estimatedMinutes),
                child: Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Icon(Icons.schedule,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.activities(config.activityCount),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              Text(context.l10n
                                  .estimatedMinutes(config.estimatedMinutes)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _CountSetting(
                id: 'newConcepts',
                title: context.l10n.newConcepts,
                description: context.l10n.newConceptsBody,
                value: config.newConcepts,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(newConcepts: value)),
              ),
              _CountSetting(
                id: 'reviews',
                title: context.l10n.scheduledReviews,
                description: context.l10n.scheduledReviewsBody,
                value: config.reviews,
                maximum: 20,
                onChanged: (value) =>
                    onChanged(config.copyWith(reviews: value)),
              ),
              _CountSetting(
                id: 'transfer',
                title: context.l10n.transferProblems,
                description: context.l10n.transferBody,
                value: config.transfer,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(transfer: value)),
              ),
              _CountSetting(
                id: 'contrast',
                title: context.l10n.contrastProblems,
                description: context.l10n.contrastBody,
                value: config.contrast,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(contrast: value)),
              ),
              _CountSetting(
                id: 'synthesis',
                title: context.l10n.synthesisChallenges,
                description: context.l10n.synthesisBody,
                value: config.synthesis,
                maximum: 5,
                onChanged: (value) =>
                    onChanged(config.copyWith(synthesis: value)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onRestoreDefaults,
                icon: const Icon(Icons.restart_alt),
                label: Text(context.l10n.restoreSession),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountSetting extends StatelessWidget {
  final String id;
  final String title;
  final String description;
  final int value;
  final int maximum;
  final ValueChanged<int> onChanged;

  const _CountSetting({
    required this.id,
    required this.title,
    required this.description,
    required this.value,
    required this.maximum,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(
          description,
          style:
              TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: context.l10n.decreaseCount(title),
          onPressed: value == 0 ? null : () => onChanged(value - 1),
          icon: const Icon(Icons.remove),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Text(
            value.toString(),
            key: Key('daily-setting-$id-value'),
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        IconButton(
          tooltip: context.l10n.increaseCount(title),
          onPressed: value == maximum ? null : () => onChanged(value + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (width < 24 * MediaQuery.textScalerOf(context).scale(16)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, const SizedBox(height: 8), controls],
            );
          }
          return Row(children: [
            Expanded(child: details),
            const SizedBox(width: 8),
            controls,
          ]);
        }),
      ),
    );
  }
}
