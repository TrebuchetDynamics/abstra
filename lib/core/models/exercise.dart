import 'dart:convert';

enum ExerciseType {
  recognition('recognition'),
  contrast('contrast'),
  application('application'),
  generation('generation'),
  counterexample('counterexample'),
  explanation('explanation'),
  transfer('transfer'),
  multiConcept('multi_concept'),
  causalStructure('causal_structure'),
  ordering('ordering'),
  graphCompletion('graph_completion');

  final String storageValue;

  const ExerciseType(this.storageValue);

  static ExerciseType fromStorage(String value) {
    return values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => throw FormatException('Unknown exercise type: $value'),
    );
  }
}

class Exercise {
  final String id;
  final ExerciseType type;
  final List<String> primaryConceptIds;
  final List<String> secondaryConceptIds;
  final int difficulty;
  final List<String> domains;
  final String prompt;
  final List<String> choices;
  final List<String> answers;
  final String explanation;
  final List<String> transferDomains;
  final Map<String, dynamic> payload;
  final String packId;
  final Exercise? _source;
  final Map<String, String> choiceLabels;

  /// The controller always operates on this immutable English record.
  Exercise get source => _source ?? this;

  const Exercise({
    required this.id,
    required this.type,
    required this.primaryConceptIds,
    this.secondaryConceptIds = const [],
    required this.difficulty,
    required this.domains,
    required this.prompt,
    this.choices = const [],
    this.answers = const [],
    this.explanation = '',
    this.transferDomains = const [],
    this.payload = const {},
    this.packId = 'core_reasoning',
  })  : _source = null,
        choiceLabels = const {},
        assert(primaryConceptIds.length > 0),
        assert(difficulty >= 1 && difficulty <= 5);

  Exercise.localized(
    Exercise source, {
    required this.prompt,
    required this.explanation,
    required this.choiceLabels,
    required this.payload,
  })  : _source = source,
        id = source.id,
        type = source.type,
        primaryConceptIds = source.primaryConceptIds,
        secondaryConceptIds = source.secondaryConceptIds,
        difficulty = source.difficulty,
        domains = source.domains,
        choices = source.choices,
        answers = source.answers,
        transferDomains = source.transferDomains,
        packId = source.packId;

  factory Exercise.fromMap(Map<String, dynamic> map) {
    return Exercise(
      id: map['id'] as String,
      type: ExerciseType.fromStorage(map['type'] as String),
      primaryConceptIds:
          List<String>.from(jsonDecode(map['primary_concept_ids'] as String)),
      secondaryConceptIds: List<String>.from(
        jsonDecode(map['secondary_concept_ids'] as String? ?? '[]'),
      ),
      difficulty: map['difficulty'] as int,
      domains: List<String>.from(jsonDecode(map['domains'] as String)),
      prompt: map['prompt'] as String,
      choices: List<String>.from(jsonDecode(map['choices'] as String? ?? '[]')),
      answers: List<String>.from(jsonDecode(map['answers'] as String? ?? '[]')),
      explanation: map['explanation'] as String? ?? '',
      transferDomains: List<String>.from(
        jsonDecode(map['transfer_domains'] as String? ?? '[]'),
      ),
      payload: Map<String, dynamic>.from(
        jsonDecode(map['payload'] as String? ?? '{}') as Map,
      ),
      packId: map['pack_id'] as String? ?? 'core_reasoning',
    );
  }

  bool get requiresSelfAssessment =>
      type == ExerciseType.generation || type == ExerciseType.explanation;

  bool get allowsMultipleSelections => type == ExerciseType.multiConcept;
  bool get requiresOrdering => type == ExerciseType.ordering;
  bool get showsCausalStructures => type == ExerciseType.causalStructure;
  bool get showsGraphCompletion => type == ExerciseType.graphCompletion;
  String? get graphTemplate => payload['graph_template'] is String
      ? payload['graph_template'] as String
      : null;
  String get missingGraphKind => payload['missing_kind'] is String
      ? payload['missing_kind'] as String
      : 'element';

  Map<String, String> get choiceDiagrams {
    final raw = payload['choice_diagrams'];
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is String)
          entry.key as String: entry.value as String,
    };
  }

  int get maximumSelections {
    final configured = payload['max_selections'];
    final requested = configured is num ? configured.toInt() : answers.length;
    final positive = requested < 1 ? 1 : requested;
    return positive > choices.length ? choices.length : positive;
  }

  bool get isSupportedInPractice =>
      requiresSelfAssessment || (choices.isNotEmpty && answers.isNotEmpty);

  Map<String, dynamic> toMap() {
    if (_source != null) return _source.toMap();
    return {
      'id': id,
      'type': type.storageValue,
      'primary_concept_ids': jsonEncode(primaryConceptIds),
      'secondary_concept_ids': jsonEncode(secondaryConceptIds),
      'difficulty': difficulty,
      'domains': jsonEncode(domains),
      'prompt': prompt,
      'choices': jsonEncode(choices),
      'answers': jsonEncode(answers),
      'explanation': explanation,
      'transfer_domains': jsonEncode(transferDomains),
      'payload': jsonEncode(payload),
      'pack_id': packId,
    };
  }
}
