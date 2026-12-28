import 'package:ergo/core/models/concept_mastery.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overall mastery remains multidimensional', () {
    const mastery = ConceptMastery(
      conceptId: 'base_rates',
      exposureCount: 8,
      recognitionScore: 0.8,
      discriminationScore: 0.6,
      applicationScore: 0.4,
      transferScore: 0.2,
    );

    expect(mastery.overallScore, closeTo(0.5, 0.0001));
    expect(mastery.overallPercentage, 50);
  });
}
