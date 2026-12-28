import 'dart:async';
import 'dart:io';

import 'package:ergo/core/content/content_pack.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept.dart';
import 'package:ergo/core/models/concept_relationship.dart';
import 'package:ergo/core/models/exercise.dart';
import 'package:ergo/features/storefront/models/catalog_item.dart';
import 'package:ergo/features/storefront/providers/storefront_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('failed download preserves installed content and exposes failure',
      () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    await database.installContentPack(
      ContentPack(
        manifest: const ContentPackManifest(
          id: 'installed_pack',
          name: 'Installed Pack',
          version: '1.0.0',
          schemaVersion: 1,
        ),
        concepts: [
          const Concept(
            id: 'retained_concept',
            name: 'Retained Concept',
            domains: ['testing'],
            difficulty: 1,
            summary: 'Previously installed content.',
            packId: 'installed_pack',
          ),
        ],
        relationships: const <ConceptRelationship>[],
        exercises: const <Exercise>[],
      ),
    );
    await database.markDlcInstalled('installed_pack', 1);
    final documentsDirectory =
        await Directory.systemTemp.createTemp('storefront_failure_test');
    addTearDown(() => documentsDirectory.delete(recursive: true));

    final container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(database),
      storefrontHttpGetProvider.overrideWith((ref) => (uri) async {
            if (uri.toString() == StorefrontNotifier.catalogUrl) {
              return http.Response('[]', 200);
            }
            throw http.ClientException('controlled offline failure', uri);
          }),
      storefrontDocumentsDirectoryProvider
          .overrideWith((ref) => () async => documentsDirectory),
    ]);
    addTearDown(container.dispose);

    final notifier = container.read(storefrontProvider.notifier);
    final initialized = Completer<void>();
    final subscription = container.listen(storefrontProvider, (previous, next) {
      if (next.downloadedItems.contains('installed_pack') &&
          !initialized.isCompleted) {
        initialized.complete();
      }
    });
    addTearDown(subscription.close);
    await initialized.future;
    final item = CatalogItem(
      id: 'failed_pack',
      categoryName: 'Category',
      subjectName: 'Subject',
      description: 'Pack whose download fails',
      colorHex: '#000000',
      downloadUrl: 'https://example.test/failed-pack.db',
      iconUrl: 'menu_book',
      sizeBytes: 3,
      questionCount: 1,
      version: 1,
    );

    await notifier.downloadAndInstall(item);

    expect((await database.getConcept('retained_concept'))?.name,
        'Retained Concept');
    expect(await database.getInstalledContentPackVersion('installed_pack'),
        '1.0.0');
    expect(await database.getInstalledDlcIds(), contains('installed_pack'));
    expect(notifier.state.error, contains("You're offline"));
    expect(notifier.state.downloadProgress, isEmpty);
  });
}
