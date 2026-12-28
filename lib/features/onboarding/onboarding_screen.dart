import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/ui/abstra_mark.dart';
import '../../core/ui/gym_theme.dart';
import '../../l10n/l10n.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _starting = false;
  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await prefs.setBool('onboarding_complete', true)) {
        if (mounted) context.goNamed('workout');
        return;
      }
    } catch (_) {
      // Keep Start available to retry a failed write.
    }
    _starting = false;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.onboardingSaveError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Scaffold(
        body: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
                  child: Center(
                      child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: box.maxHeight, maxWidth: 540),
                    child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              const ColoredBox(
                                  color: GymColors.yellow,
                                  child: Padding(
                                      padding: EdgeInsets.all(8),
                                      child: AbstraMark(size: 38))),
                              const SizedBox(width: 14),
                              Expanded(
                                  child: Text(s.appName,
                                      style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800))),
                            ]),
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 28),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(s.gymIntro,
                                          style: const TextStyle(
                                              fontSize: 38,
                                              fontWeight: FontWeight.w800,
                                              height: 1.08,
                                              letterSpacing: -1.2)),
                                      const SizedBox(height: 18),
                                      Text(s.gymIntroBody,
                                          style: const TextStyle(
                                              fontSize: 18, height: 1.38)),
                                    ])),
                            FilledButton(
                                onPressed: _start,
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(60)),
                                child: Text(s.gymStart)),
                          ],
                        )),
                  )),
                )));
  }
}
