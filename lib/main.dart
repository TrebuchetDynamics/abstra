import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/content/bundled_content_pack_loader.dart';
import 'core/content/bundled_curriculum_bootstrapper.dart';
import 'core/router/app_router.dart';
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
  runApp(
    ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(dbService),
        initialLanguageProvider.overrideWithValue(language),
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

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: languages.supportedLocales,
      localeListResolutionCallback: languages.resolve,
      locale: ref.watch(activeLocaleProvider),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6200EE),
          brightness: Brightness.light,
          surface: const Color(0xFFF8F9FA),
          onSurface: const Color(0xFF202124),
          primaryContainer: const Color(0xFFE8DEF8),
          onPrimaryContainer: const Color(0xFF1D192B),
        ),
        useMaterial3: true,
        fontFamily: 'Inter',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.black.withValues(alpha: 0.05)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFBB86FC),
          brightness: Brightness.dark,
          surface: const Color(0xFF121212),
          onSurface: const Color(0xFFE8EAED),
          primaryContainer: const Color(0xFF4A4458),
          onPrimaryContainer: const Color(0xFFE8DEF8),
        ),
        useMaterial3: true,
        fontFamily: 'Inter',
        textTheme: Theme.of(context).textTheme.apply(
              bodyColor: const Color(0xFFE8EAED),
              displayColor: const Color(0xFFE8EAED),
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
          ),
        ),
      ),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
