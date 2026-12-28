import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../l10n/language.dart';
import '../gym/feedback.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.l10n;
    final feedback = ref.watch(feedbackProvider);
    Future<void> update({bool? haptics, bool? sound}) async {
      final saved = await ref
          .read(feedbackProvider.notifier)
          .set(haptics: haptics, sound: sound);
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.gymSaveError)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body:
          ListView(padding: const EdgeInsets.fromLTRB(8, 8, 8, 24), children: [
        const _LanguageTile(),
        const Divider(),
        SwitchListTile(
          secondary: const Icon(Icons.vibration),
          title: Text(strings.gymHaptics),
          subtitle: Text(strings.gymHapticsInfo),
          value: feedback.haptics,
          onChanged: (value) => update(haptics: value),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.volume_up_outlined),
          title: Text(strings.gymSound),
          subtitle: Text(strings.gymSoundInfo),
          value: feedback.sound,
          onChanged: (value) => update(sound: value),
        ),
        const Divider(),
        ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(strings.aboutCredits),
            subtitle: Text(strings.aboutSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.pushNamed('about')),
      ]),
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
