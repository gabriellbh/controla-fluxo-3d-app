import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CA-M005-08: o custo vai e volta como texto', () {
    const huge = '999999999998.999999';
    final type = toMaterialTypeSummary({
      'id': 't',
      'name': 'PLA',
      'default_cost_per_kg': huge,
      'default_cost_updated_at': null,
      'active': [
        {'count': 3},
      ],
      'archived': <Object>[],
    });
    expect(type.defaultCostPerKg, Decimal(huge));
    expect((type.activeRolls, type.archivedRolls), (3, null));
    expect(materialTypeValues((name: 'PLA', defaultCostPerKg: Decimal(huge))), {
      'name': 'PLA',
      'default_cost_per_kg': huge,
    });
  });

  test('RF-M005-06: custo vazio é nulo, nunca zero', () {
    expect(
      materialTypeValues((name: 'PLA', defaultCostPerKg: null)),
      containsPair('default_cost_per_kg', null),
    );
  });
}
