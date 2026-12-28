import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import 'gym_theme.dart';

class MainLayout extends StatelessWidget {
  const MainLayout({super.key, required this.navigationShell});
  final Widget navigationShell;

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final selected = path.startsWith('/library')
        ? 1
        : path.startsWith('/progress')
            ? 2
            : path.startsWith('/settings')
                ? 3
                : 0;
    final large = MediaQuery.textScalerOf(context).scale(12) > 17 &&
        MediaQuery.sizeOf(context).width < 560;
    Widget tab(int index, String label, IconData icon, VoidCallback action) {
      final active = index == selected;
      return Expanded(
          child: Semantics(
              selected: active,
              button: true,
              label: label,
              excludeSemantics: true,
              onTap: action,
              child: InkWell(
                  onTap: action,
                  child: ColoredBox(
                    color: active ? GymColors.yellow : Colors.transparent,
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!large)
                                Icon(icon,
                                    color: active ? GymColors.ink : null),
                              Text(label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: active ? GymColors.ink : null)),
                            ])),
                  ))));
    }

    final s = context.l10n;
    final tabs = [
      tab(0, s.gymToday, Icons.fitness_center, () => context.goNamed('today')),
      tab(1, s.gymLibrary, Icons.menu_book_outlined,
          () => context.goNamed('library')),
      tab(2, s.gymProgress, Icons.bar_chart, () => context.goNamed('progress')),
      tab(3, s.settings, Icons.tune, () => context.goNamed('settings')),
    ];
    return Scaffold(
        body: navigationShell,
        bottomNavigationBar: Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Divider(height: 1),
            if (large) ...[
              Row(children: tabs.take(2).toList()),
              Row(children: tabs.skip(2).toList())
            ] else
              Row(children: tabs),
          ]),
        ));
  }
}
