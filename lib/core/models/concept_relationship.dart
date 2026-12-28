enum ConceptRelationshipType {
  requires('REQUIRES'),
  relatedTo('RELATED_TO'),
  contrastsWith('CONTRASTS_WITH'),
  specialCaseOf('SPECIAL_CASE_OF'),
  generalizes('GENERALIZES'),
  causes('CAUSES'),
  measuredBy('MEASURED_BY'),
  applicationOf('APPLICATION_OF'),
  oftenConfusedWith('OFTEN_CONFUSED_WITH');

  final String storageValue;

  const ConceptRelationshipType(this.storageValue);

  static ConceptRelationshipType fromStorage(String value) {
    return values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => throw FormatException('Unknown relationship type: $value'),
    );
  }
}

class ConceptRelationship {
  final String sourceConceptId;
  final String targetConceptId;
  final ConceptRelationshipType type;
  final String packId;

  const ConceptRelationship({
    required this.sourceConceptId,
    required this.targetConceptId,
    required this.type,
    this.packId = 'core_reasoning',
  });

  factory ConceptRelationship.fromMap(Map<String, dynamic> map) {
    return ConceptRelationship(
      sourceConceptId: map['source_concept_id'] as String,
      targetConceptId: map['target_concept_id'] as String,
      type: ConceptRelationshipType.fromStorage(map['type'] as String),
      packId: map['pack_id'] as String? ?? 'core_reasoning',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'source_concept_id': sourceConceptId,
      'target_concept_id': targetConceptId,
      'type': type.storageValue,
      'pack_id': packId,
    };
  }
}
