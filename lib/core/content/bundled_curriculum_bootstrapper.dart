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
      final pack = await loader.load(root);
      final installedVersion = await database.getInstalledContentPackVersion(
        pack.manifest.id,
      );
      if (installedVersion != pack.manifest.version) {
        await database.installContentPack(pack);
      }
    }
  }
}
