import 'dart:io';

import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/features/storefront/models/catalog_item.dart';
import 'package:ergo/features/storefront/providers/storefront_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class _MockDatabaseService extends Mock implements DatabaseService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory documentsDirectory;
  late _MockDatabaseService databaseService;
  late ProviderContainer container;
  late List<Uri> httpRequests;

  setUp(() async {
    documentsDirectory =
        await Directory.systemTemp.createTemp('storefront_test');
    httpRequests = [];
    databaseService = _MockDatabaseService();
    when(() => databaseService.getInstalledDlcIds())
        .thenAnswer((_) async => {});
    when(() => databaseService.mergeDlcDatabase(any())).thenThrow(
      StateError('merge failed'),
    );

    container = ProviderContainer(overrides: [
      databaseServiceProvider.overrideWithValue(databaseService),
      storefrontHttpGetProvider.overrideWith((ref) => (uri) async {
            httpRequests.add(uri);
            if (uri.toString() == StorefrontNotifier.catalogUrl) {
              return http.Response(
                '[{"id":"catalog-pack","categoryName":"Category",'
                '"subjectName":"Subject","downloadUrl":"https://example.com/pack.db",'
                '"sizeBytes":3,"questionCount":1,"version":1}]',
                200,
              );
            }
            return http.Response.bytes([1, 2, 3], 200);
          }),
      storefrontDocumentsDirectoryProvider
          .overrideWith((ref) => () async => documentsDirectory),
    ]);
  });

  tearDown(() async {
    container.dispose();
    await documentsDirectory.delete(recursive: true);
  });

  test('removes temporary database when merge fails', () async {
    final item = CatalogItem(
      id: 'test-pack',
      categoryName: 'Category',
      subjectName: 'Subject',
      description: 'Test pack',
      colorHex: '#000000',
      downloadUrl: 'https://example.com/test-pack.db',
      iconUrl: 'menu_book',
      sizeBytes: 3,
      questionCount: 1,
      version: 1,
    );
    final notifier = container.read(storefrontProvider.notifier);

    await notifier.downloadAndInstall(item);

    expect(File('${documentsDirectory.path}/temp_${item.id}.db').existsSync(),
        isFalse);
    expect(notifier.state.downloadProgress, isEmpty);
    expect(notifier.state.downloadedItems, isNot(contains(item.id)));
    verify(() => databaseService.mergeDlcDatabase(
        '${documentsDirectory.path}/temp_${item.id}.db')).called(1);
    verifyNever(() => databaseService.markDlcInstalled(item.id, item.version));
  });

  test('fetches catalog through the injected HTTP provider', () async {
    final notifier = container.read(storefrontProvider.notifier);

    await notifier.fetchCatalog();

    expect(notifier.state.items, hasLength(1));
    expect(notifier.state.items.single.id, 'catalog-pack');
    expect(notifier.state.items.single.subjectName, 'Subject');
    expect(httpRequests, isNotEmpty);
    expect(
      httpRequests,
      everyElement(Uri.parse(StorefrontNotifier.catalogUrl)),
    );
  });
}
