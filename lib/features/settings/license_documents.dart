import 'dart:ui' show Locale;

import 'package:flutter/services.dart';

/// Always provide the original notice, including in the Spanish preview.
Future<({String original, String? translation})> loadLicenseDocuments(
  AssetBundle bundle,
  Locale locale,
) async {
  final original = await bundle.loadString('LICENSE');
  final translation = locale.languageCode == 'es'
      ? await bundle.loadString('assets/licenses/mit_es.txt')
      : null;
  return (original: original, translation: translation);
}
