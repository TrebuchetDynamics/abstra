import 'dart:io';

import 'package:ergo/core/audio/audio_service.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/features/storefront/providers/storefront_provider.dart';
import 'package:ergo/features/storefront/storefront_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class _MockDatabaseService extends Mock implements DatabaseService {}

class _MockAudioService extends Mock implements AudioService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory documentsDirectory;
  late _MockDatabaseService databaseService;
  late Set<String> installedIds;
  late List<Uri> requests;

  setUp(() async {
    documentsDirectory =
        await Directory.systemTemp.createTemp('storefront_ui_test');
    installedIds = {};
    requests = [];
    databaseService = _MockDatabaseService();
    when(() => databaseService.getInstalledDlcIds())
        .thenAnswer((_) async => Set<String>.of(installedIds));
    when(() => databaseService.mergeDlcDatabase(any()))
        .thenAnswer((_) async {});
    when(() => databaseService.markDlcInstalled(any(), any()))
        .thenAnswer((invocation) async {
      installedIds.add(invocation.positionalArguments[0] as String);
    });
  });

  tearDown(() async {
    await documentsDirectory.delete(recursive: true);
  });

  testWidgets('browses catalog and installs a pack from the Store',
      (tester) async {
    final audioService = _MockAudioService();
    when(audioService.playClick).thenAnswer((_) async {});
    final container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(databaseService),
      audioServiceProvider.overrideWithValue(audioService),
      storefrontHttpGetProvider.overrideWith((ref) => (uri) async {
            requests.add(uri);
            if (uri.toString() == StorefrontNotifier.catalogUrl) {
              return http.Response(
                '[{"id":"catalog-pack","categoryName":"Reasoning",'
                '"subjectName":"Pattern Logic","description":"Practice patterns",'
                '"downloadUrl":"https://example.test/catalog-pack.db",'
                '"sizeBytes":3,"questionCount":1,"version":1}]',
                200,
              );
            }
            return http.Response.bytes([1, 2, 3], 200);
          }),
      storefrontDocumentsDirectoryProvider
          .overrideWith((ref) => () async => documentsDirectory),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: StorefrontScreen()),
    ));

    await tester.pumpAndSettle();
    expect(find.text('Pattern Logic'), findsOneWidget);
    expect(find.text('Get'), findsOneWidget);
    expect(requests, contains(Uri.parse(StorefrontNotifier.catalogUrl)));

    await tester.runAsync(() => tester.tap(find.text('Get')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (!container
              .read(storefrontProvider)
              .downloadedItems
              .contains('catalog-pack') &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(
        requests, contains(Uri.parse('https://example.test/catalog-pack.db')));
    expect(installedIds, contains('catalog-pack'));
    expect(find.text('Installed'), findsOneWidget);
    expect(File('${documentsDirectory.path}/temp_catalog-pack.db').existsSync(),
        isFalse);
    verify(() => databaseService.mergeDlcDatabase(
        '${documentsDirectory.path}/temp_catalog-pack.db')).called(1);
    verify(() => databaseService.markDlcInstalled('catalog-pack', 1)).called(1);
  });
}
