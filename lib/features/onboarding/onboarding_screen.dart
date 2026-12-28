import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  List<_SlideData> _slides(BuildContext context) => [
        _SlideData(
          icon: Icons.hub_rounded,
          title: context.l10n.welcome,
          subtitle: context.l10n.welcomeBody,
          color: const Color(0xFF6200EE),
        ),
        _SlideData(
          icon: Icons.psychology_alt_rounded,
          title: context.l10n.onboardingRecognize,
          subtitle: context.l10n.onboardingRecognizeBody,
          color: const Color(0xFF00796B),
        ),
        _SlideData(
          icon: Icons.compare_arrows_rounded,
          title: context.l10n.onboardingTransfer,
          subtitle: context.l10n.onboardingTransferBody,
          color: const Color(0xFFE65100),
        ),
        _SlideData(
          icon: Icons.offline_bolt_rounded,
          title: context.l10n.onboardingOffline,
          subtitle: context.l10n.onboardingOfflineBody,
          color: const Color(0xFF2E7D32),
        ),
      ];

  Future<void> _finishOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await prefs.setBool('onboarding_complete', true)) {
        if (mounted) context.goNamed('home');
        return;
      }
    } catch (_) {
      // A failed write and a missing preference store share a retry action.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.onboardingSaveError)),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slides = _slides(context);
    final isLast = _currentPage == slides.length - 1;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Visibility(
                visible: !isLast,
                maintainAnimation: true,
                maintainState: true,
                maintainSize: true,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finishOnboarding,
                    child: Text(context.l10n.skip,
                        style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 15)),
                  ),
                )),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: slides.length,
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  return LayoutBuilder(
                      builder: (context, viewport) => SingleChildScrollView(
                          child: ConstrainedBox(
                              constraints:
                                  BoxConstraints(minHeight: viewport.maxHeight),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 28, vertical: 12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(28),
                                      decoration: BoxDecoration(
                                        color:
                                            slide.color.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(slide.icon,
                                          size: 64, color: slide.color),
                                    ),
                                    const SizedBox(height: 40),
                                    Text(
                                      slide.title,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      slide.subtitle,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                        height: 1.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ))));
                },
              ),
            ),

            // Dots + button
            Padding(
              padding: const EdgeInsets.all(24),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8,
                children: [
                  Semantics(
                      label: context.l10n
                          .slideNumber(_currentPage + 1, slides.length),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          slides.length,
                          (i) => AnimatedContainer(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: i == _currentPage ? 24 : 8,
                            decoration: BoxDecoration(
                              color: i == _currentPage
                                  ? slides[_currentPage].color
                                  : theme.colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      )),
                  // Next / Get Started
                  FilledButton(
                    onPressed: isLast
                        ? _finishOnboarding
                        : () {
                            if (reduceMotion) {
                              _controller.jumpToPage(_currentPage + 1);
                            } else {
                              _controller.nextPage(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: slides[_currentPage].color,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      isLast ? context.l10n.getStarted : context.l10n.next,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _SlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}
