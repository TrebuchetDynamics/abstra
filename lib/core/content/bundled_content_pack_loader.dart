import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'content_pack.dart';
import 'content_pack_parser.dart';

class BundledContentPackLoader {
  final AssetBundle bundle;
  final ContentPackParser parser;
  final bool preview;

  const BundledContentPackLoader({
    required this.bundle,
    this.preview = false,
    this.parser = const ContentPackParser(),
  });

  String _root(String path) =>
      path.endsWith('/') ? path.substring(0, path.length - 1) : path;

  Future<ContentPackManifest> loadManifest(String rootPath) async =>
      parser.parseManifest(
          await bundle.loadString('${_root(rootPath)}/manifest.yaml'));

  Future<ContentPack> load(String rootPath) async {
    final root = _root(rootPath);
    final manifestYaml = await bundle.loadString('$root/manifest.yaml');
    final manifest = parser.parseManifest(manifestYaml);
    final overlays = <String, String>{};
    final documents = await Future.wait([
      bundle.loadString('$root/${manifest.conceptsFile}'),
      bundle.loadString('$root/${manifest.relationshipsFile}'),
      ...manifest.exerciseFiles.map(
        (file) => bundle.loadString('$root/$file'),
      ),
    ]);

    await Future.wait([
      for (final entry in manifest.overlayFiles.entries)
        for (final file in entry.value) 'i18n/${entry.key}/$file',
    ].map((path) async {
      try {
        overlays[path] = await bundle.loadString('$root/$path');
      } on FlutterError {
        // Preview resolves missing items from the source and logs each ID.
        if (!preview) rethrow;
      }
    }));

    return parser.parse(
      overlayYamls: overlays,
      preview: preview,
      manifestYaml: manifestYaml,
      conceptsYaml: documents[0],
      relationshipsYaml: documents[1],
      exerciseYamls: documents.skip(2).toList(growable: false),
    );
  }
}
