import 'package:flutter/material.dart';

import '../drills/station.dart';

abstract final class GymColors {
  static const yellow = Color(0xFFFFCB1F);
  static const ink = Color(0xFF15130C);
  static const night = Color(0xFF12110E);
  static const red = Color(0xFFD92B1C);
  static const blue = Color(0xFF1B4FD1);
  static const green = Color(0xFF0A7A43);
}

extension StationStyle on Station {
  Color get color => switch (this) {
        Station.estimate => GymColors.red,
        Station.hold => GymColors.blue,
        Station.claim => GymColors.green,
        Station.rule => Colors.white,
      };
  Color get foreground => this == Station.rule ? GymColors.ink : Colors.white;
}

const figureStyle = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
    fontWeight: FontWeight.w800,
    height: 1.06);

Duration gymMotion(BuildContext context, [int milliseconds = 180]) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);

// Keep the native predictive back gesture. The default Android route takes
// 450 ms, long enough to get in the way of opening and resuming a drill.
class _GymTransitions extends PredictiveBackPageTransitionsBuilder {
  const _GymTransitions(this.transitionDuration);

  @override
  final Duration transitionDuration;
}

ThemeData gymTheme(Brightness brightness, {bool reducedMotion = false}) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? GymColors.night : Colors.white;
  final text = dark ? Colors.white : GymColors.ink;
  final primary = dark ? GymColors.yellow : GymColors.ink;
  final muted = dark ? const Color(0xFFDED9CC) : const Color(0xFF534F46);
  final panel = dark ? const Color(0xFF26241E) : const Color(0xFFF5F4F0);
  final scheme =
      ColorScheme.fromSeed(seedColor: GymColors.yellow, brightness: brightness)
          .copyWith(
    primary: primary,
    onPrimary: dark ? GymColors.ink : Colors.white,
    secondary: primary,
    onSecondary: dark ? GymColors.ink : Colors.white,
    primaryContainer: GymColors.yellow,
    onPrimaryContainer: GymColors.ink,
    secondaryContainer: panel,
    onSecondaryContainer: text,
    surface: surface,
    onSurface: text,
    onSurfaceVariant: muted,
    surfaceContainer: panel,
    surfaceContainerLow: panel,
    surfaceContainerHigh: panel,
    surfaceContainerHighest: panel,
    outline: muted,
    outlineVariant: dark ? const Color(0xFF4E493B) : const Color(0xFFE2DFD7),
    error: dark ? const Color(0xFFFFB4AB) : GymColors.red,
    surfaceTint: Colors.transparent,
  );
  const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(4)));
  const min = Size(48, 48);
  const button = TextStyle(fontWeight: FontWeight.w700, fontSize: 16);
  return ThemeData(
    brightness: brightness,
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      TargetPlatform.android: reducedMotion
          ? const _GymTransitions(Duration.zero)
          : const _GymTransitions(Duration(milliseconds: 180)),
    }),
    colorScheme: scheme,
    fontFamily: 'Inter',
    useMaterial3: true,
    scaffoldBackgroundColor: surface,
    dividerColor: scheme.outlineVariant,
    appBarTheme: AppBarThemeData(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            color: text,
            fontWeight: FontWeight.w800,
            fontSize: 23)),
    cardTheme: CardThemeData(
        elevation: 0, shape: const RoundedRectangleBorder(), color: panel),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: min,
            shape: shape,
            backgroundColor: GymColors.yellow,
            foregroundColor: GymColors.ink,
            textStyle: button)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            minimumSize: min,
            shape: shape,
            foregroundColor: text,
            textStyle: button)),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            minimumSize: min,
            shape: shape,
            foregroundColor: primary,
            textStyle: button)),
  );
}
