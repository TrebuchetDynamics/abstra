import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/ui/abstra_mark.dart';
import '../../l10n/l10n.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.readOnboardingComplete});

  final Future<bool> Function()? readOnboardingComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), _continue);
  }

  Future<void> _continue() async {
    var onboarded = false;
    try {
      onboarded = await (widget.readOnboardingComplete?.call() ??
          _readOnboardingComplete());
    } catch (_) {
      // A failed read uses the same default as a missing key.
    }
    if (mounted) context.goNamed(onboarded ? 'home' : 'onboarding');
  }

  Future<bool> _readOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_complete') ?? false;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AbstraMark.background,
        body: Center(
          child: Semantics(
            image: true,
            label: context.l10n.appName,
            child: const AbstraMark(),
          ),
        ),
      );
}
