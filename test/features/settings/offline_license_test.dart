import 'dart:io';

import 'package:ergo/features/settings/about_screen.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Run file reads in the widget test's clock. The asset test below separately
// checks that both files are included in the real bundle.
class _LocalFiles extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = File('LICENSE').readAsStringSync();
  final spanish = File('assets/licenses/mit_es.txt').readAsStringSync();

  test('the APK assets include the unchanged project notice', () async {
    final bytes = await rootBundle.load('LICENSE');
    expect(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        File('LICENSE').readAsBytesSync());
    expect(await rootBundle.loadString('LICENSE'), original);
    expect(await rootBundle.loadString('assets/licenses/mit_es.txt'), spanish);
  });

  for (final locale in [const Locale('en'), const Locale('es')]) {
    testWidgets(
        'About opens both offline license pages in ${locale.languageCode}',
        (tester) async {
      final labels = lookupAppLocalizations(locale);
      await tester.pumpWidget(DefaultAssetBundle(
          bundle: _LocalFiles(),
          child: MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AboutScreen(),
          )));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(labels.viewLicense), 250);
      await tester.tap(find.text(labels.viewLicense));
      await tester.pumpAndSettle();
      expect(find.text(labels.mitTitle), findsOneWidget);
      if (locale.languageCode == 'es') {
        expect(labels.termSoftware, 'Software');
        expect(find.text(spanish), findsOneWidget);
        expect(find.text(original), findsNothing);
        await tester.ensureVisible(find.text(labels.licenseOriginal));
        await tester.tap(find.text(labels.licenseOriginal));
        await tester.pumpAndSettle();
      }
      expect(find.text(original), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(labels.packageLicenses));
      await tester.tap(find.text(labels.packageLicenses));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LicensePage), findsOneWidget);
    });
  }
}
