import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:ergo/core/content/bundled_curriculum_bootstrapper.dart';
import 'package:ergo/core/database/database_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('installs the bundled curriculum into an empty local database',
      () async {
    final database = DatabaseService();
    await database.init(
      path: inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(database.close);
    final bootstrapper = BundledCurriculumBootstrapper(
      database: database,
      loader: BundledContentPackLoader(bundle: rootBundle),
    );

    await bootstrapper.ensureInstalled();

    expect(
      await database.getInstalledContentPackVersion('core_reasoning'),
      '0.20.0',
    );
    expect((await database.getConcept('base_rates'))?.name, 'Base Rates');
    expect((await database.getConcept('collider'))?.name, 'Collider');
    expect((await database.getConcept('abduction'))?.name, 'Abduction');
    expect(
        (await database.getConcept('expected_value'))?.name, 'Expected Value');
    expect((await database.getConcept('stock_flow'))?.name, 'Stock and Flow');
    expect(
        (await database.getConcept('counterfactual'))?.name, 'Counterfactual');
    expect((await database.getConcept('feedback'))?.name, 'Feedback');
    expect((await database.getConcept('optimization'))?.name, 'Optimization');
    expect((await database.getConcept('uncertainty'))?.name, 'Uncertainty');
    expect(
        (await database.getConcept('bayes_theorem'))?.name, "Bayes' Theorem");
    expect(await database.getExercisesForConcept('base_rates'), hasLength(14));
    expect(
      await database.getInstalledContentPackVersion('controlled_language'),
      '0.1.0',
    );
    expect((await database.getConcept('condition_before_action'))?.name,
        'Condition Before Action');
    expect(
      await database.getExercisesForConcept('meaning_preservation'),
      hasLength(9),
    );
  });
}
