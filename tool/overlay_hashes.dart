import 'dart:io';

import 'package:ergo/core/content/content_overlay.dart';
import 'package:ergo/core/content/content_pack_parser.dart';

/// Read only. An editor must compare the source and translation before
/// updating a hash or sending the item for human review.
void main(List<String> arguments) {
  if (arguments.isEmpty) {
    stderr.writeln(
        'Usage: dart run tool/overlay_hashes.dart PACK_DIRECTORY [ID ...]');
    exitCode = 64;
    return;
  }
  String read(String file) =>
      File('${arguments.first}/$file').readAsStringSync();
  const parser = ContentPackParser();
  final yaml = read('manifest.yaml');
  final manifest = parser.parseManifest(yaml);
  final sources = parser.parse(
    manifestYaml: yaml,
    conceptsYaml: read(manifest.conceptsFile),
    relationshipsYaml: read(manifest.relationshipsFile),
    exerciseYamls: manifest.exerciseFiles.map(read).toList(),
    preview: true, // The source may not have an overlay yet.
  );
  final items = {
    for (final c in sources.concepts) c.id: c.toMap(),
    for (final e in sources.exercises) e.id: e.toMap(),
  };
  final ids = arguments.length == 1 ? items.keys : arguments.skip(1);
  for (final id in ids) {
    final item = items[id];
    if (item == null) {
      stderr.writeln('Unknown source ID: $id');
      exitCode = 1;
    } else {
      stdout.writeln('$id ${sourceHash(item)}');
    }
  }
}
