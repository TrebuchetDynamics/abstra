import 'package:ergo/core/router/app_router.dart';
import 'package:ergo/features/settings/providers/analytics_provider.dart';
import 'package:ergo/features/settings/settings_screen.dart';
import 'package:ergo/l10n/language.dart';
import 'package:ergo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _preview = LanguagePolicy(debug: true, preview: true);
const _releaseWithFlag = LanguagePolicy(debug: false, preview: true);

Future<ProviderContainer> _openSettings(
    WidgetTester tester, LanguagePolicy policy,
    {String? stored}) async {
  SharedPreferences.setMockInitialValues({
    if (stored != null) LanguageController.preferenceKey: stored,
  });
  tester.platformDispatcher.localesTestValue = [const Locale('es', 'MX')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final container = ProviderContainer(overrides: [
    languagePolicyProvider.overrideWithValue(policy),
    initialLanguageProvider
        .overrideWithValue(await LanguageController.readPreference()),
    analyticsProvider.overrideWith((_) async => const AnalyticsData(
          totalQuizzes: 3,
          averageAccuracy: 62.5,
          totalTimeSpentSeconds: 97,
        )),
  ]);
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);
  addTearDown(router.dispose);
  router.go('/settings');
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const AbstraApp(),
  ));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  test('Spanish requires both a debug build and an explicit opt-in', () {
    for (final policy in [
      const LanguagePolicy(debug: false, preview: false),
      const LanguagePolicy(debug: true, preview: false),
      _releaseWithFlag,
    ]) {
      expect(policy.choices, [AppLanguage.system, AppLanguage.english]);
      expect(policy.supportedLocales, [const Locale('en')]);
      expect(policy.available(AppLanguage.spanish), AppLanguage.system);
      expect(
          policy.resolve([const Locale('es', 'MX')], policy.supportedLocales),
          const Locale('en'));
    }
    expect(LanguagePolicy.current.spanishEnabled,
        const bool.fromEnvironment('ABSTRA_SPANISH_PREVIEW'));
  });

  test('System follows the primary locale, including Spanish variants', () {
    for (final locale in [
      const Locale('es'),
      const Locale('es', 'MX'),
      const Locale('es', 'ES'),
      const Locale('es', '419'),
    ]) {
      expect(_preview.resolve([locale], _preview.supportedLocales),
          const Locale('es'));
    }
    for (final locales in <List<Locale>?>[
      null,
      [],
      [const Locale('fr'), const Locale('es')]
    ]) {
      expect(_preview.resolve(locales, _preview.supportedLocales),
          const Locale('en'));
    }
  });

  testWidgets('release keeps an es-MX device with a saved preview in English',
      (tester) async {
    final container =
        await _openSettings(tester, _releaseWithFlag, stored: 'es');
    expect(container.read(languageProvider), AppLanguage.system);
    expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).supportedLocales,
        [const Locale('en')]);
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Ajustes'), findsNothing);
    await _tap(tester, 'Language');
    expect(find.text('System'), findsWidgets);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Español'), findsNothing);
    expect(
        await container
            .read(languageProvider.notifier)
            .select(AppLanguage.spanish),
        isFalse);
    expect(await LanguageController.readPreference(), AppLanguage.spanish);
  });

  testWidgets(
      'picker updates the existing route, saves choices and restores System',
      (tester) async {
    final container = await _openSettings(tester, _preview, stored: 'en');
    final original = tester.element(find.byType(SettingsScreen));
    expect(find.text('Language'), findsOneWidget);
    await _tap(tester, 'Language');
    await _tap(tester, 'Español');
    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Ajustes'), findsWidgets);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(tester.element(find.byType(SettingsScreen)), same(original));
    expect(await LanguageController.readPreference(), AppLanguage.spanish);

    await _tap(tester, 'Idioma');
    await _tap(tester, 'English');
    expect(find.text('Language'), findsOneWidget);
    expect(await LanguageController.readPreference(), AppLanguage.english);

    await _tap(tester, 'Language');
    await _tap(tester, 'System');
    expect(find.text('Idioma'), findsOneWidget);
    expect(await LanguageController.readPreference(), AppLanguage.system);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(LanguageController.preferenceKey), isFalse);
    tester.platformDispatcher.localesTestValue = [const Locale('fr', 'FR')];
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/settings');
  });

  testWidgets('an unknown saved code falls back to System', (tester) async {
    final container = await _openSettings(tester, _preview, stored: 'invalid');
    expect(container.read(languageProvider), AppLanguage.system);
    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Sistema'), findsOneWidget);
  });
}
