import 'package:flutter/foundation.dart';

import '../content/content_overlay.dart';

/// Match an overlay to the exact version being displayed, including when a
/// session still holds an earlier version of an exercise from the same ID.
ContentOverlay? overlayFor({
  required String id,
  required String locale,
  required Map<String, ContentOverlay> overlays,
  required Map<String, dynamic> Function() source,
}) {
  final overlay = overlays[id];
  if (overlay != null && overlay.sourceHash == sourceHash(source())) {
    return overlay;
  }
  if (kDebugMode) {
    final reason = overlay == null ? 'Missing' : 'Outdated';
    debugPrint('$reason $locale overlay for $id. Using English source.');
  }
  return null;
}
