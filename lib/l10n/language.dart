import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  system(null),
  english(Locale('en')),
  spanish(Locale('es'));

  const AppLanguage(this.locale);

  final Locale? locale;
}

/// The preview switch cannot enable unfinished Spanish in profile or release.
class LanguagePolicy {
  const LanguagePolicy({required bool debug, required bool preview})
      : spanishEnabled = debug && preview;

  static const current = LanguagePolicy(
    debug: kDebugMode,
    preview: bool.fromEnvironment('ABSTRA_SPANISH_PREVIEW'),
  );

  final bool spanishEnabled;

  List<AppLanguage> get choices => [
        AppLanguage.system,
        AppLanguage.english,
        if (spanishEnabled) AppLanguage.spanish,
      ];

  List<Locale> get supportedLocales =>
      choices.map((language) => language.locale).whereType<Locale>().toList();

  // Only the primary device language determines the System choice.
  Locale resolve(List<Locale>? locales, Iterable<Locale> supported) =>
      spanishEnabled && locales?.firstOrNull?.languageCode == 'es'
          ? const Locale('es')
          : const Locale('en');

  AppLanguage available(AppLanguage language) =>
      choices.contains(language) ? language : AppLanguage.system;
}

final languagePolicyProvider = Provider((_) => LanguagePolicy.current);
final initialLanguageProvider = Provider((_) => AppLanguage.system);

final languageProvider =
    StateNotifierProvider<LanguageController, AppLanguage>((ref) {
  return LanguageController(
    ref.watch(languagePolicyProvider),
    ref.watch(initialLanguageProvider),
  );
});

/// The app and content repositories resolve System through the same policy.
final activeLocaleProvider = Provider<Locale>((ref) {
  final policy = ref.watch(languagePolicyProvider);
  final selection = ref.watch(languageProvider).locale;
  if (selection != null) return selection;
  if (!policy.spanishEnabled) return const Locale('en');

  final binding = WidgetsBinding.instance;
  final observer = _LocaleObserver(ref.invalidateSelf);
  binding.addObserver(observer);
  ref.onDispose(() => binding.removeObserver(observer));
  return policy.resolve(
      binding.platformDispatcher.locales, policy.supportedLocales);
});

class _LocaleObserver with WidgetsBindingObserver {
  _LocaleObserver(this.onChanged);
  final VoidCallback onChanged;

  @override
  void didChangeLocales(List<Locale>? locales) => onChanged();
}

class LanguageController extends StateNotifier<AppLanguage> {
  LanguageController(this.policy, AppLanguage initial)
      : super(policy.available(initial));

  static const preferenceKey = 'abstra.language';
  final LanguagePolicy policy;

  static Future<AppLanguage> readPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final code = preferences.getString(preferenceKey);
      return AppLanguage.values.firstWhere(
        (language) => language.locale?.languageCode == code,
        orElse: () => AppLanguage.system,
      );
    } catch (_) {
      // A missing or unreadable preference must not prevent startup.
      return AppLanguage.system;
    }
  }

  Future<bool> select(AppLanguage language) async {
    if (state == language) return true;
    if (!policy.choices.contains(language)) return false;
    final previous = state;
    state = language;
    try {
      final preferences = await SharedPreferences.getInstance();
      final code = language.locale?.languageCode;
      final success = code == null
          ? await preferences.remove(preferenceKey)
          : await preferences.setString(preferenceKey, code);
      if (success) return true;
    } catch (_) {
      // Surface a localized error and restore the previous selection below.
    }
    if (mounted && state == language) state = previous;
    return false;
  }
}
