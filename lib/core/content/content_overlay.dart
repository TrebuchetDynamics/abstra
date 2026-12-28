import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/concept.dart';
import '../models/exercise.dart';

/// Fingerprint the full source record, including choice order and grading.
/// The model encodes SQLite list columns as JSON. Normalize the one nested
/// map, payload, too, so changing YAML key order never invalidates a label.
String sourceHash(Map<String, dynamic> source) {
  Object? sorted(Object? value) {
    if (value is Map) {
      return {
        for (final key in value.keys.cast<String>().toList()..sort())
          key: sorted(value[key]),
      };
    }
    if (value is List) return value.map(sorted).toList();
    return value;
  }

  final normalized = {
    ...source,
    if (source['payload'] is String) 'payload': jsonDecode(source['payload']),
  };
  return sha256.convert(utf8.encode(jsonEncode(sorted(normalized)))).toString();
}

/// Display strings are associated with IDs by their order in the
/// English item, never by comparing translated strings.
class ContentOverlay {
  final String id;
  final String locale;
  final String sourceHash;
  final String review;
  final Map<String, dynamic> fields;

  const ContentOverlay._(
      this.id, this.locale, this.sourceHash, this.review, this.fields);

  factory ContentOverlay.parse(String locale, Map<String, dynamic> row) {
    final id = row['id'];
    final hash = row['source_hash'];
    final review = row['review'];
    if (id is! String ||
        id.isEmpty ||
        hash is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(hash) ||
        (review != 'pending' && review != 'reviewed')) {
      throw FormatException('Invalid overlay metadata for $locale/$id');
    }
    final fields = Map.of(row)
      ..remove('id')
      ..remove('source_hash')
      ..remove('review');
    return ContentOverlay._(
        id, locale, hash, review as String, Map.unmodifiable(fields));
  }

  factory ContentOverlay.fromMap(Map<String, Object?> row) => ContentOverlay._(
      row['item_id'] as String,
      row['locale'] as String,
      row['source_hash'] as String,
      row['review'] as String,
      jsonDecode(row['fields'] as String) as Map<String, dynamic>);

  Map<String, Object?> toMap() => {
        'locale': locale,
        'source_hash': sourceHash,
        'review': review,
        'fields': jsonEncode(fields),
      };

  void validateConcept(Concept source) {
    _validateFields({
      'name',
      'summary',
      if (source.intuition.isNotEmpty) 'intuition',
      if (source.canonicalExample.isNotEmpty) 'canonical_example',
      if (source.whyItHappens.isNotEmpty) 'why_it_happens',
      if (source.commonMistake.isNotEmpty) 'common_mistake',
    }, const {});
  }

  void validateExercise(Exercise source) {
    _validateFields({
      'prompt',
      if (source.explanation.isNotEmpty) 'explanation',
      if (source.graphTemplate != null) 'graph_template',
    }, {
      if (source.choices.isNotEmpty) 'choice_labels': source.choices.length,
      if (source.choiceDiagrams.isNotEmpty)
        'choice_diagrams': source.choices.length,
    });
  }

  void _validateFields(Set<String> text, Map<String, int> lists) {
    bool valid(Object? value) => value is String && value.trim().isNotEmpty;
    if (fields.length != text.length + lists.length ||
        text.any((key) => !valid(fields[key]))) {
      throw FormatException(
          'Missing or unexpected text fields for $locale/$id');
    }
    for (final entry in lists.entries) {
      final values = fields[entry.key];
      if (values is! List ||
          values.length != entry.value ||
          !values.every(valid)) {
        throw FormatException('Invalid ${entry.key} for $locale/$id');
      }
      if (entry.key == 'choice_labels' &&
          values
                  .cast<String>()
                  .map((s) => s.trim().toLowerCase())
                  .toSet()
                  .length !=
              values.length) {
        throw FormatException('Duplicate choice labels for $locale/$id');
      }
    }
  }

  Concept translateConcept(Concept source) => Concept.fromMap({
        ...source.toMap(),
        ...fields,
      }, source: source);

  Exercise translateExercise(Exercise source) {
    final labels = fields['choice_labels'] as List? ?? const [];
    final diagrams = fields['choice_diagrams'] as List?;
    return Exercise.localized(
      source,
      prompt: fields['prompt'] as String,
      explanation: fields['explanation'] as String? ?? '',
      choiceLabels: Map.fromIterables(source.choices, labels.cast<String>()),
      payload: {
        ...source.payload,
        if (fields.containsKey('graph_template'))
          'graph_template': fields['graph_template'],
        if (diagrams != null)
          'choice_diagrams':
              Map.fromIterables(source.choices, diagrams.cast<String>()),
      },
    );
  }
}
