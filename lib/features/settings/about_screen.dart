import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/abstra_mark.dart';
import '../../l10n/l10n.dart';
import 'license_documents.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _repository = 'https://github.com/TrebuchetDynamics/abstra';
  static const _author = 'https://github.com/dev-Aatif';

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.about)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AbstraMark.background,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const AbstraMark(size: 64),
            ),
          ),
          const SizedBox(height: 16),
          Text(strings.appName,
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center),
          Text(strings.version('1.0.0'), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(strings.aboutSummary, textAlign: TextAlign.center),
          _Section(
            title: strings.aboutFoundation,
            children: [
              Text(strings.aboutCredit),
              const SizedBox(height: 8),
              Text(strings.aboutCopyright),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.viewLicense),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const _MitLicense()),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.packageLicenses),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: strings.appName,
                  applicationIcon: const ColoredBox(
                    color: AbstraMark.background,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: AbstraMark(size: 48),
                    ),
                  ),
                ),
              ),
              _Link(title: strings.aboutAuthor, url: _author),
              _Link(title: strings.aboutUpstream, url: '$_author/Ergo'),
            ],
          ),
          _Section(
            title: strings.aboutPrivacy,
            children: [Text(strings.aboutPrivacyBody)],
          ),
          _Section(
            title: strings.aboutLinks,
            children: [
              _Link(title: strings.aboutSource, url: _repository),
              _Link(
                title: strings.aboutIssues,
                subtitle: strings.aboutIssuesDetail,
                url: '$_repository/issues/new',
              ),
            ],
          ),
          _Section(
            title: strings.aboutTech,
            children: [
              for (final detail in [
                strings.aboutFlutter,
                strings.aboutRiverpod,
                strings.aboutSqlite,
                strings.aboutRouting,
                strings.aboutCharts,
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(detail),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MitLicense extends StatelessWidget {
  const _MitLicense();

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(strings.mitTitle)),
      body: FutureBuilder(
        future: loadLicenseDocuments(
            DefaultAssetBundle.of(context), Localizations.localeOf(context)),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(strings.licenseError));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final documents = snapshot.requireData;
          final original = SelectableText(documents.original);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: documents.translation == null
                ? original
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(strings.licenseTranslation,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      SelectableText(documents.translation!),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(strings.licenseOriginal),
                        children: [original],
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                const SizedBox(height: 10),
                ...children,
              ],
            ),
          ),
        ),
      );
}

class _Link extends StatelessWidget {
  const _Link({required this.title, required this.url, this.subtitle});
  final String title;
  final String url;
  final String? subtitle;

  Future<void> _open(BuildContext context) async {
    try {
      if (await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // A platform failure and an unavailable browser use the same message.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.aboutOpenError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: const Icon(Icons.open_in_new_rounded),
        onTap: () => _open(context),
      );
}
