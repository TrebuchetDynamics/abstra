import 'dart:ui' show Locale;

import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/bundled_curriculum_bootstrapper.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:ergo/core/models/concept_mastery.dart';
import 'package:ergo/core/repositories/learning_providers.dart';
import 'package:ergo/features/daily/daily_session_planner.dart';
import 'package:ergo/features/daily/daily_session_providers.dart';
import 'package:ergo/features/search/universal_search_engine.dart';
import 'package:ergo/features/search/universal_search_providers.dart';
import 'package:ergo/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('Riverpod exposes installed concepts and their exercises', () async {
    SharedPreferences.setMockInitialValues({});
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    await BundledCurriculumBootstrapper(
      database: database,
      loader: BundledContentPackLoader(bundle: rootBundle),
    ).ensureInstalled();
    await database.upsertConceptMastery(
      const ConceptMastery(
        conceptId: 'opportunity_cost',
        exposureCount: 4,
        recognitionScore: 0.8,
        discriminationScore: 0.6,
        applicationScore: 0.4,
        transferScore: 0.2,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        databaseServiceProvider.overrideWithValue(database),
      ],
    );
    addTearDown(container.dispose);

    final concepts = await container.read(conceptsProvider.future);
    final exercises = await container.read(
      exercisesForConceptProvider('opportunity_cost').future,
    );
    final connections = await container.read(
      connectedConceptsProvider('probability').future,
    );
    final mastery = await container.read(
      conceptMasteryProvider('opportunity_cost').future,
    );
    final dailyPlan = await container.read(dailySessionPlanProvider.future);
    final searchResults = await container.read(
      universalSearchProvider((
        query: 'probability',
        labels: lookupAppLocalizations(const Locale('en')),
      )).future,
    );

    expect(
      searchResults.any((result) =>
          result.kind == UniversalSearchResultKind.concept &&
          result.concept.id == 'probability'),
      isTrue,
    );
    expect(
      searchResults.any(
        (result) => result.kind == UniversalSearchResultKind.exercise,
      ),
      isTrue,
    );
    final spanishResults = await container.read(
      universalSearchProvider((
        query: 'LOGICA',
        labels: lookupAppLocalizations(const Locale('es')),
      )).future,
    );
    expect(
      spanishResults.any((result) =>
          result.kind == UniversalSearchResultKind.concept &&
          result.concept.id == 'logic'),
      isTrue,
    );
    expect(dailyPlan.count(DailyActivityKind.newConcept), 3);
    expect(dailyPlan.count(DailyActivityKind.transfer), 4);
    expect(dailyPlan.count(DailyActivityKind.contrast), 2);
    expect(mastery?.overallPercentage, 50);
    expect(concepts.map((concept) => concept.id), contains('opportunity_cost'));
    expect(
        exercises.map((exercise) => exercise.id),
        containsAll([
          'opportunity_personal_001',
          'opportunity_business_001',
          'opportunity_policy_001',
        ]));
    expect(
      connections.map((connection) => connection.concept.id),
      containsAll(['base_rates', 'regression_to_mean', 'abstraction']),
    );
    expect(
      connections.every((connection) =>
          connection.relationship.sourceConceptId == 'probability' ||
          connection.relationship.targetConceptId == 'probability'),
      isTrue,
    );
  });
}
