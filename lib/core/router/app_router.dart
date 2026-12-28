import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/home/home_screen.dart';
import '../../features/concepts/concept_library_screen.dart';
import '../../features/concepts/concept_page.dart';
import '../../features/category/category_screen.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/storefront/storefront_screen.dart';
import '../../features/analytics/learning_analytics_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/settings/about_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/daily/daily_session_screen.dart';
import '../../features/daily/daily_session_settings_screen.dart';
import '../../features/daily/daily_practice_screen.dart';
import '../../features/search/universal_search_screen.dart';
import '../../features/graph/knowledge_graph_screen.dart';
import '../../features/skills/skill_tree_screen.dart';
import '../ui/main_layout.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'shell');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return MainLayout(navigationShell: child);
        },
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            builder: (context, state) => const ConceptLibraryScreen(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/storefront',
            name: 'storefront',
            builder: (context, state) => const StorefrontScreen(),
          ),
          GoRoute(
            path: '/history',
            name: 'history',
            builder: (context, state) => const LearningAnalyticsScreen(),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/skills',
        name: 'skills',
        builder: (context, state) => const SkillTreeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/graph',
        name: 'graph',
        builder: (context, state) => const KnowledgeGraphScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/search',
        name: 'search',
        builder: (context, state) => const UniversalSearchScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/daily',
        name: 'daily',
        builder: (context, state) => const DailySessionScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/daily/settings',
        name: 'daily-settings',
        builder: (context, state) => const DailySessionSettingsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/daily/practice',
        name: 'daily-practice',
        builder: (context, state) => const DailyPracticeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/concept/:id',
        name: 'concept',
        builder: (context, state) => ConceptPage(
          conceptId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/practice/:conceptId',
        name: 'practice',
        builder: (context, state) => PracticeScreen(
          conceptId: state.pathParameters['conceptId']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/quiz-library',
        name: 'quiz-library',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/category/:id',
        name: 'category',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra as Map<String, dynamic>?;
          final colorHex = extra?['color'] as String? ?? '#607D8B';

          return CategoryScreen(
            categoryId: id,
            colorHex: colorHex,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/quiz/:subjectId',
        name: 'quiz',
        builder: (context, state) {
          final subjectId = state.pathParameters['subjectId']!;
          final extra = state.extra as Map<String, dynamic>?;
          final colorHex = extra?['color'] as String? ?? '#607D8B';

          return QuizScreen(
            subjectId: subjectId,
            colorHex: colorHex,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/about',
        name: 'about',
        builder: (context, state) => const AboutScreen(),
      ),
    ],
  );
});
