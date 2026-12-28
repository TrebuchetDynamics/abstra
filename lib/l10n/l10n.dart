import 'package:flutter/widgets.dart';

import '../core/models/concept_relationship.dart';
import '../core/models/exercise.dart';
import 'generated/app_localizations.dart';
import 'language.dart';

export 'generated/app_localizations.dart';
export 'terms.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension LocalizedLabels on AppLocalizations {
  String languageName(AppLanguage language) => switch (language) {
        AppLanguage.system => systemLanguage,
        AppLanguage.english => englishLanguage,
        AppLanguage.spanish => spanishLanguage,
      };

  String exerciseLabel(ExerciseType type) => switch (type) {
        ExerciseType.recognition => recognition,
        ExerciseType.contrast => contrast,
        ExerciseType.application => application,
        ExerciseType.generation => generation,
        ExerciseType.counterexample => counterexample,
        ExerciseType.explanation => explanation,
        ExerciseType.transfer => transfer,
        ExerciseType.multiConcept => synthesis,
        ExerciseType.causalStructure => causalStructure,
        ExerciseType.ordering => ordering,
        ExerciseType.graphCompletion => graphCompletion,
      };

  String relationship(ConceptRelationshipType type, {bool outgoing = true}) =>
      switch (type) {
        ConceptRelationshipType.requires =>
          outgoing ? relationRequires : relationRequiredBy,
        ConceptRelationshipType.relatedTo => relationRelated,
        ConceptRelationshipType.contrastsWith => relationContrasts,
        ConceptRelationshipType.specialCaseOf =>
          outgoing ? relationSpecialCase : relationHasSpecialCase,
        ConceptRelationshipType.generalizes =>
          outgoing ? relationGeneralizes : relationGeneralizedBy,
        ConceptRelationshipType.causes =>
          outgoing ? relationCauses : relationCausedBy,
        ConceptRelationshipType.measuredBy =>
          outgoing ? relationMeasuredBy : relationMeasures,
        ConceptRelationshipType.applicationOf =>
          outgoing ? relationApplication : relationHasApplication,
        ConceptRelationshipType.oftenConfusedWith => relationConfused,
      };

  String missingGraphItem(String kind) => switch (kind) {
        'cause' => missingCause,
        'concept' => missingConcept,
        'conclusion' => missingConclusion,
        'denominator' => missingDenominator,
        'operation' => missingOperation,
        'outflow' => missingOutflow,
        'process' => missingProcess,
        'relationship' => missingRelationship,
        'representation' => missingRepresentation,
        'statistic' => missingStatistic,
        _ => missingElement,
      };

  // These are diagram and answer codes, not translations of free-form choices.
  String choiceLabel(String source) => switch (source) {
        'yes' => answerYes,
        'no' => answerNo,
        'chain' => causalChain,
        'direct_cause' => directCause,
        'common_cause' => termCommonCause,
        'contradicts' => contradicts,
        'supports' => supports,
        'requires' => relationRequires,
        'mean' => mean,
        'median' => median,
        _ => source,
      };
}
