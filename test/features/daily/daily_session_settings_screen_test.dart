import 'package:ergo/features/daily/daily_session_settings_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('adjusts, summarizes, and persists the daily mix',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DailySessionSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily session settings'), findsOneWidget);
    expect(find.text('18 activities'), findsOneWidget);
    expect(find.text('About 19 minutes'), findsOneWidget);
    expect(
      find.byKey(const Key('daily-setting-newConcepts-value')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Increase New concepts'));
    await tester.pump();
    expect(find.text('19 activities'), findsOneWidget);
    expect(find.text('About 20 minutes'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Daily session updated'), findsOneWidget);
    final storage = await SharedPreferences.getInstance();
    expect(storage.getInt('abstra.daily.new_concepts'), 4);
    expect(tester.takeException(), isNull);
  });
}
