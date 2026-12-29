import 'package:controla_fluxo_3d/features/products/data/product_dto.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:flutter_test/flutter_test.dart';

import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';

void main() {
  ProductInput input(Product from) => (
    details: (
      name: from.name,
      sku: from.sku,
      description: from.description,
      notes: from.notes,
      categoryId: from.category?.id,
      isActive: from.isActive,
      photoId: from.photoId,
      salePrice: from.salePrice,
    ),
    simulationId: from.simulation?.id,
    costOrigin: from.costOrigin,
    unitCost: from.unitCost,
    suggestedPrice: from.suggestedPrice,
    fees: from.fees,
    technical: from.technical,
    costing: from.costing,
  );

  /// A linha como o banco a devolve.
  Map<String, dynamic> row(Product from) => {
    ...productParams(input(from)),
    'id': 'p1',
    'version': 2,
    'created_at': '2026-12-24T12:00:00Z',
    'updated_at': '2026-12-24T12:00:00Z',
    'category': {'id': 'c1', 'name': 'Decoração'},
    'simulation': from.simulation == null
        ? null
        : {'id': from.simulation!.id, 'name': from.simulation!.name},
    'materials': [
      for (final (index, line) in productMaterialParams(input(from)).indexed)
        {...line, 'position': index + 1},
    ],
  };

  test('CA-M010-01: os três grupos vão e voltam sem mudar', () {
    final saved = product();
    final read = toProduct(row(saved));
    expect(read.unitCost, saved.unitCost);
    expect(read.fees, saved.fees);
    expect(read.technical!.materials, saved.technical!.materials);
    expect(read.costing!.cost.total, saved.costing!.cost.total);
    expect(read.info.version, 2);
  });

  test('RN-010-18: sem composição, o material não leva custo', () {
    final saved = manualProduct(technical: technical());
    final read = toProduct(row(saved));
    expect(read.costing, isNull);
    expect(read.technical!.materials.single.costPerKg, isNull);
    expect(read.technical!.failureRate, d('5.00'));
  });

  test('RN-010-08: produto só comercial', () {
    final read = toProduct(row(manualProduct()));
    expect(read.technical, isNull);
    expect(read.costing, isNull);
    expect(productMaterialParams(input(read)), isEmpty);
  });

  test('RN-010-07: as taxas do produto vencem as da composição', () {
    final saved = product(savedFees: fees(commission: '19.00'));
    expect(productParams(input(saved))['commission_percent'], '19.00');
  });
}
