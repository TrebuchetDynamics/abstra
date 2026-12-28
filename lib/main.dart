import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/content/bundled_content_pack_loader.dart';
import 'core/content/bundled_curriculum_bootstrapper.dart';
import 'core/router/app_router.dart';
import 'core/ui/gym_theme.dart';
import 'features/gym/feedback.dart';
import 'core/database/database_service.dart';
import 'l10n/l10n.dart';
import 'l10n/language.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error handler
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  // Initialize SQLite
  final dbService = DatabaseService();
  await dbService.init();
  await BundledCurriculumBootstrapper(
    database: dbService,
    loader: BundledContentPackLoader(
        bundle: rootBundle, preview: LanguagePolicy.current.spanishEnabled),
  ).ensureInstalled();

  final language = await LanguageController.readPreference();
  final feedback = await FeedbackSettings.read();
  runApp(
    ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(dbService),
        initialLanguageProvider.overrideWithValue(language),
        initialFeedbackProvider.overrideWithValue(feedback),
      ],
      child: const AbstraApp(),
    ),
  );
}

class AbstraApp extends ConsumerWidget {
  const AbstraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final languages = ref.watch(languagePolicyProvider);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: languages.supportedLocales,
      localeListResolutionCallback: languages.resolve,
      locale: ref.watch(activeLocaleProvider),
      theme: gymTheme(Brightness.light, reducedMotion: reducedMotion),
      darkTheme: gymTheme(Brightness.dark, reducedMotion: reducedMotion),
      themeAnimationDuration:
          reducedMotion ? Duration.zero : kThemeAnimationDuration,
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(child: child ?? const SizedBox.shrink()),
      ),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
