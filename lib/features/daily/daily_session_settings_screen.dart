import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'daily_session_planner.dart';
import 'daily_session_providers.dart';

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
        const SnackBar(content: Text('Daily session updated')),
      );
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedConfig = ref.watch(dailySessionConfigProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily session settings'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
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
            child: const Text('Loading daily session settings…'),
          ),
        ),
        error: (error, _) => Center(
          child: OutlinedButton.icon(
            onPressed: () => ref.invalidate(dailySessionConfigProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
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
                'Build a session you can finish',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose the mix. Abstra will adapt when a requested activity is unavailable.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                label:
                    '${config.activityCount} activities, about ${config.estimatedMinutes} minutes',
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
                                '${config.activityCount} activities',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              Text('About ${config.estimatedMinutes} minutes'),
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
                title: 'New concepts',
                description: 'Introduce unfamiliar mental models.',
                value: config.newConcepts,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(newConcepts: value)),
              ),
              _CountSetting(
                id: 'reviews',
                title: 'Scheduled reviews',
                description: 'Strengthen concepts that are due.',
                value: config.reviews,
                maximum: 20,
                onChanged: (value) =>
                    onChanged(config.copyWith(reviews: value)),
              ),
              _CountSetting(
                id: 'transfer',
                title: 'Transfer problems',
                description: 'Recognize a structure in a different domain.',
                value: config.transfer,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(transfer: value)),
              ),
              _CountSetting(
                id: 'contrast',
                title: 'Contrast problems',
                description: 'Distinguish concepts that are easy to confuse.',
                value: config.contrast,
                maximum: 10,
                onChanged: (value) =>
                    onChanged(config.copyWith(contrast: value)),
              ),
              _CountSetting(
                id: 'synthesis',
                title: 'Synthesis challenges',
                description: 'Combine several abstractions in one scenario.',
                value: config.synthesis,
                maximum: 5,
                onChanged: (value) =>
                    onChanged(config.copyWith(synthesis: value)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onRestoreDefaults,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Restore default mix'),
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Decrease $title',
              onPressed: value == 0 ? null : () => onChanged(value - 1),
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 32,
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
              tooltip: 'Increase $title',
              onPressed: value == maximum ? null : () => onChanged(value + 1),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
  }
}
