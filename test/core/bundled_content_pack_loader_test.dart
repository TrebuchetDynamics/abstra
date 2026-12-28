import 'package:ergo/core/content/bundled_content_pack_loader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the bundled Core Reasoning pack from Flutter assets', () async {
    final pack = await BundledContentPackLoader(bundle: rootBundle).load(
      'assets/packs/core-reasoning',
    );

    expect(pack.manifest.id, 'core_reasoning');
    expect(pack.manifest.version, '0.20.0');
    expect(pack.concepts, hasLength(50));
    expect(pack.exercises, hasLength(352));
    expect(
      pack.exercises.map((exercise) => exercise.id),
      containsAll([
        'abstraction_generation_001',
        'synthesis_branch_performance_001',
        'regression_explanation_001',
        'selection_bias_counterexample_001',
        'opportunity_cost_ordering_001',
        'collider_admission_001',
        'mediator_graph_001',
        'collider_application_001',
        'abduction_transfer_001',
        'necessary_sufficient_application_001',
        'conditional_probability_transfer_001',
        'variance_application_001',
        'stock_flow_transfer_001',
        'correlation_explanation_001',
        'mechanism_transfer_001',
        'falsifiability_application_001',
        'compounding_explanation_001',
        'feedback_application_001',
        'bottleneck_transfer_001',
        'optimization_application_001',
        'second_order_effects_transfer_001',
        'uncertainty_application_001',
        'bayes_theorem_application_001',
        'calibration_transfer_001',
        'expected_value_ordering_002',
        'variance_graph_002',
        'percentage_application_002',
        'correlation_graph_002',
        'logic_ordering_002',
        'necessary_sufficient_graph_002',
      ]),
    );
    expect(
      pack.exercises.map((exercise) => exercise.type.storageValue).toSet(),
      containsAll([
        'recognition',
        'contrast',
        'application',
        'transfer',
        'generation',
        'multi_concept',
        'explanation',
        'counterexample',
        'ordering',
        'causal_structure',
        'graph_completion',
      ]),
    );
  });
}
