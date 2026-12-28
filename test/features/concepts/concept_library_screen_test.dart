import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/concepts/concept_library_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the Abstra promise and available concepts',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const concepts = [
      Concept(
        id: 'abstraction',
        name: 'Abstraction',
        domains: ['logic', 'computer_science'],
        difficulty: 1,
        summary: 'Preserve relevant structure while hiding irrelevant detail.',
      ),
      Concept(
        id: 'base_rates',
        name: 'Base Rates',
        domains: ['probability', 'medicine'],
        difficulty: 2,
        summary: 'Start with the background frequency before new evidence.',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          conceptsProvider.overrideWith((ref) async => concepts),
        ],
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ConceptLibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Abstra'), findsOneWidget);
    expect(find.text('Learn the patterns behind everything.'), findsOneWidget);
    expect(find.text('Abstraction'), findsOneWidget);
    expect(find.text('Base Rates'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
