import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/concepts/concept_library_screen.dart';
import '../../features/concepts/concept_page.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/analytics/learning_analytics_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/settings/about_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/search/universal_search_screen.dart';
import '../../features/graph/knowledge_graph_screen.dart';
import '../../features/skills/skill_tree_screen.dart';
import '../../features/gym/today_screen.dart';
import '../../features/gym/workout_screen.dart';
import '../drills/station.dart';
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
            name: 'today',
            builder: (context, state) => const TodayScreen(),
          ),
          GoRoute(
            path: '/library',
            name: 'library',
            builder: (context, state) => const ConceptLibraryScreen(),
          ),
          GoRoute(
            path: '/progress',
            name: 'progress',
            builder: (context, state) => const LearningAnalyticsScreen(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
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
        path: '/workout',
        name: 'workout',
        builder: (context, state) =>
            WorkoutScreen(solo: state.extra as Station?),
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
        path: '/about',
        name: 'about',
        builder: (context, state) => const AboutScreen(),
      ),
    ],
  );
});
