import 'package:flutter/services.dart';

import 'content_pack.dart';
import 'content_pack_parser.dart';

class BundledContentPackLoader {
  final AssetBundle bundle;
  final ContentPackParser parser;

  const BundledContentPackLoader({
    required this.bundle,
    this.parser = const ContentPackParser(),
  });

  Future<ContentPack> load(String rootPath) async {
    final root = rootPath.endsWith('/')
        ? rootPath.substring(0, rootPath.length - 1)
        : rootPath;
    final manifestYaml = await bundle.loadString('$root/manifest.yaml');
    final manifest = parser.parseManifest(manifestYaml);
    final documents = await Future.wait([
      bundle.loadString('$root/${manifest.conceptsFile}'),
      bundle.loadString('$root/${manifest.relationshipsFile}'),
      ...manifest.exerciseFiles.map(
        (file) => bundle.loadString('$root/$file'),
      ),
    ]);

    return parser.parse(
      manifestYaml: manifestYaml,
      conceptsYaml: documents[0],
      relationshipsYaml: documents[1],
      exerciseYamls: documents.skip(2).toList(growable: false),
    );
  }
}
