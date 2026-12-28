import 'package:controla_fluxo_3d/features/printers/data/printer_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CA-M004-01: os campos vazios são enviados como nulo', () {
    final params = printerParams((
      name: 'A1',
      manufacturer: null,
      model: null,
      purchasePrice: null,
      lifespanHours: null,
      defaultPower: null,
      maxPower: null,
      standbyPower: null,
      maintenanceCostPerHour: null,
      notes: null,
      materialPowers: [],
    ));
    expect(params.keys, hasLength(11));
    expect(params['p_material_powers'], isEmpty);
    expect(params.values.where((v) => v == null), hasLength(9));
  });
}
