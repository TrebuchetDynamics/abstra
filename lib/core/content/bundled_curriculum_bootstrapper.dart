import 'package:flutter/foundation.dart';

import '../database/database_service.dart';
import 'bundled_content_pack_loader.dart';

class BundledCurriculumBootstrapper {
  static const defaultPackRoots = <String>[
    'assets/packs/core-reasoning',
    'assets/packs/controlled-language',
  ];

  final DatabaseService database;
  final BundledContentPackLoader loader;
  final List<String> packRoots;

  const BundledCurriculumBootstrapper({
    required this.database,
    required this.loader,
    this.packRoots = defaultPackRoots,
  });

  Future<void> ensureInstalled() async {
    for (final root in packRoots) {
      final manifest = await loader.loadManifest(root);
      final installedVersion = await database.getInstalledContentPackVersion(
        manifest.id,
      );
      if (installedVersion == manifest.version) continue;
      try {
        await database.installContentPack(await loader.load(root));
      } catch (error) {
        // Keep a previous, intact pack usable offline and retry next launch.
        // A failed first install or an unreadable database must still surface.
        if (installedVersion == null ||
            await database.getInstalledContentPackVersion(manifest.id) !=
                installedVersion) {
          rethrow;
        }
        if (kDebugMode) {
          debugPrint('Failed to update ${manifest.id} (${error.runtimeType}). '
              'Keeping $installedVersion.');
        }
      }
    }
  }
}
