import 'dart:convert';

class Concept {
  final String id;
  final String name;
  final List<String> domains;
  final int difficulty;
  final String summary;
  final String intuition;
  final String canonicalExample;
  final String whyItHappens;
  final String commonMistake;
  final List<String> applications;
  final List<String> tags;
  final String packId;
  final Concept? _source;

  Concept get source => _source ?? this;

  const Concept({
    required this.id,
    required this.name,
    required this.domains,
    required this.difficulty,
    required this.summary,
    this.intuition = '',
    this.canonicalExample = '',
    this.whyItHappens = '',
    this.commonMistake = '',
    this.applications = const [],
    this.tags = const [],
    this.packId = 'core_reasoning',
    Concept? source,
  })  : _source = source,
        assert(difficulty >= 1 && difficulty <= 5);

  factory Concept.fromMap(Map<String, dynamic> map, {Concept? source}) {
    return Concept(
      source: source,
      id: map['id'] as String,
      name: map['name'] as String,
      domains: List<String>.from(jsonDecode(map['domains'] as String)),
      difficulty: map['difficulty'] as int,
      summary: map['summary'] as String,
      intuition: map['intuition'] as String? ?? '',
      canonicalExample: map['canonical_example'] as String? ?? '',
      whyItHappens: map['why_it_happens'] as String? ?? '',
      commonMistake: map['common_mistake'] as String? ?? '',
      applications:
          List<String>.from(jsonDecode(map['applications'] as String? ?? '[]')),
      tags: List<String>.from(jsonDecode(map['tags'] as String? ?? '[]')),
      packId: map['pack_id'] as String? ?? 'core_reasoning',
    );
  }

  Map<String, dynamic> toMap() {
    if (_source != null) return _source.toMap();
    return {
      'id': id,
      'name': name,
      'domains': jsonEncode(domains),
      'difficulty': difficulty,
      'summary': summary,
      'intuition': intuition,
      'canonical_example': canonicalExample,
      'why_it_happens': whyItHappens,
      'common_mistake': commonMistake,
      'applications': jsonEncode(applications),
      'tags': jsonEncode(tags),
      'pack_id': packId,
    };
  }
}
