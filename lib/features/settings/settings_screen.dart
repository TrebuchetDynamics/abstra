import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../l10n/language.dart';
import 'providers/analytics_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.l10n;
    final analytics = ref.watch(analyticsProvider);
    final scheme = Theme.of(context).colorScheme;

    void unavailable(String message) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const Card(child: _LanguageTile()),
          _SectionTitle(strings.settingsProgress),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: analytics.when(
                data: (data) => Wrap(
                  alignment: WrapAlignment.spaceAround,
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _StatTile(
                      value: data.totalQuizzes.toString(),
                      label: strings.quizCountLabel,
                      icon: Icons.quiz_rounded,
                    ),
                    _StatTile(
                      value: strings.quizAccuracy(data.averageAccuracy / 100),
                      label: strings.accuracy,
                      icon: Icons.gps_fixed_rounded,
                    ),
                    _StatTile(
                      value: strings.minutesShort(
                          (data.totalTimeSpentSeconds / 60).round()),
                      label: strings.time,
                      icon: Icons.timer_rounded,
                    ),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Text(strings.progressError),
              ),
            ),
          ),
          _SectionTitle(strings.settingsData),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_rounded),
                  title: Text(strings.exportData),
                  subtitle: Text(strings.comingSoon),
                  onTap: () => unavailable(strings.exportUnavailable),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: Text(strings.importData),
                  subtitle: Text(strings.comingSoon),
                  onTap: () => unavailable(strings.importUnavailable),
                ),
              ],
            ),
          ),
          _SectionTitle(strings.settingsApp),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded, color: scheme.primary),
              title: Text(strings.aboutCredits),
              subtitle: Text(strings.aboutSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.pushNamed('about'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends ConsumerWidget {
  const _LanguageTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(languageProvider);
    final choices = ref.watch(languagePolicyProvider).choices;
    return ListTile(
      leading: const Icon(Icons.language),
      title: Text(context.l10n.language),
      subtitle: Text(context.l10n.languageName(selected)),
      trailing: const Icon(Icons.expand_more),
      onTap: () async {
        final choice = await showDialog<AppLanguage>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(context.l10n.language),
            children: [
              for (final language in choices)
                ListTile(
                  selected: language == selected,
                  title: Text(context.l10n.languageName(language)),
                  trailing:
                      language == selected ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(context, language),
                ),
            ],
          ),
        );
        if (choice == null || !context.mounted) return;
        final saved = await ref.read(languageProvider.notifier).select(choice);
        if (!saved && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.languageSaveError)),
          );
        }
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
        child: Text(label, style: Theme.of(context).textTheme.labelLarge),
      );
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(value, style: theme.textTheme.titleLarge),
        Text(label,
            textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
