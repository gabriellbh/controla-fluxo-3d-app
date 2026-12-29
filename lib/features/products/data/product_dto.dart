// Linha do banco <-> produto. Os decimais chegam e saem como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../channels/domain/channel.dart';
import '../../simulations/data/costing_dto.dart';
import '../../simulations/domain/simulation.dart';
import '../domain/product.dart';

const _origins = {
  CostOrigin.simulation: 'simulation',
  CostOrigin.manual: 'manual',
  CostOrigin.recalculation: 'recalculation',
};

const _bases = {
  FixedFeeBasis.perUnit: 'per_unit',
  FixedFeeBasis.perOrder: 'per_order',
};

K _keyOf<K>(Map<K, String> map, Object? value) =>
    map.entries.firstWhere((entry) => entry.value == value).key;

Decimal _required(Map<String, dynamic> row, String column) =>
    Decimal(row[column] as String);

ProductFees _fees(Map<String, dynamic> row) {
  final basis = row['fixed_fee_basis'];
  return (
    channelId: row['sales_channel_id'] as String,
    channelName: row['sales_channel_name'] as String,
    commission: _required(row, 'commission_percent'),
    tax: _required(row, 'tax_percent'),
    fixedFee: _required(row, 'fixed_fee'),
    fixedFeeBasis: basis == null ? null : _keyOf(_bases, basis),
    unitsPerOrder: row['units_per_order'] as int?,
  );
}

ProductSummary toProductSummary(Map<String, dynamic> row) => ProductSummary(
  id: row['id'] as String,
  name: row['name'] as String,
  sku: row['sku'] as String?,
  categoryName: (row['category'] as Map?)?['name'] as String?,
  isActive: row['is_active'] as bool,
  photoId: row['photo_id'] as String?,
  createdAt: row['created_at'] as String,
  unitCost: _required(row, 'unit_cost'),
  salePrice: _required(row, 'sale_price'),
  fees: _fees(row),
);

TechnicalData? _technical(Map<String, dynamic> row) {
  if (row['printer_id'] == null) return null;
  // Os `check` do banco garantem o grupo inteiro.
  final materials = (row['materials'] as List).cast<Map<String, dynamic>>()
    ..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));
  return TechnicalData(
    printerId: row['printer_id'] as String,
    printerName: row['printer_name'] as String,
    pieces: row['pieces'] as int,
    printMinutes: row['print_minutes'] as int,
    preparationMinutes: row['preparation_minutes'] as int,
    finishingMinutes: row['finishing_minutes'] as int,
    assemblyMinutes: row['assembly_minutes'] as int,
    failureRate: _required(row, 'failure_rate_percent'),
    extraCosts: _required(row, 'extra_costs'),
    extraCostsDescription: row['extra_costs_description'] as String?,
    materials: [
      for (final line in materials)
        (
          materialTypeId: line['material_type_id'] as String,
          materialName: line['material_name'] as String,
          rollId: line['filament_roll_id'] as String?,
          rollLabel: line['roll_label'] as String?,
          weight: _required(line, 'weight_g'),
          costPerKg: readDecimalColumn(line['cost_per_kg']),
        ),
    ],
  );
}

Product toProduct(Map<String, dynamic> row) {
  final category = row['category'] as Map?;
  final simulation = row['simulation'] as Map?;
  return Product(
    info: recordInfo(row),
    name: row['name'] as String,
    sku: row['sku'] as String?,
    description: row['description'] as String?,
    notes: row['notes'] as String?,
    category: category == null
        ? null
        : (id: category['id'] as String, name: category['name'] as String),
    isActive: row['is_active'] as bool,
    simulation: simulation == null
        ? null
        : (id: simulation['id'] as String, name: simulation['name'] as String),
    photoId: row['photo_id'] as String?,
    costOrigin: _keyOf(_origins, row['cost_origin']),
    unitCost: _required(row, 'unit_cost'),
    salePrice: _required(row, 'sale_price'),
    suggestedPrice: readDecimalColumn(row['suggested_price']),
    fees: _fees(row),
    technical: _technical(row),
    // As taxas da composição são as salvas no produto até o próximo
    // recálculo (RN-010-07).
    costing: row['total_cost'] == null ? null : toCostingSnapshot(row),
  );
}

CostChange toCostChange(Map<String, dynamic> row) => (
  id: row['id'] as String,
  previousCost: _required(row, 'previous_cost'),
  newCost: _required(row, 'new_cost'),
  reason: row['reason'] == 'manual'
      ? CostReason.manual
      : CostReason.recalculation,
  changedAt: row['changed_at'] as String,
  changedBy: (row['author'] as Map?)?['name'] as String?,
);

OriginatedProduct toOriginated(Map<String, dynamic> row) => (
  id: row['id'] as String,
  name: row['name'] as String,
  isActive: row['is_active'] as bool,
);

/// Os dados do formulário.
Map<String, Object?> detailsParams(ProductDetails value) => {
  'name': value.name,
  'sku': value.sku,
  'description': value.description,
  'notes': value.notes,
  'category_id': value.categoryId,
  'is_active': value.isActive,
  'photo_id': value.photoId,
  'sale_price': value.salePrice.value,
};

Map<String, Object?> _feesParams(ProductFees fees) => {
  'sales_channel_id': fees.channelId,
  'sales_channel_name': fees.channelName,
  'commission_percent': fees.commission.value,
  'tax_percent': fees.tax.value,
  'fixed_fee': fees.fixedFee.value,
  'fixed_fee_basis': _bases[fees.fixedFeeBasis],
  'units_per_order': fees.unitsPerOrder,
};

Map<String, Object?> _technicalParams(TechnicalData value) => {
  'printer_id': value.printerId,
  'printer_name': value.printerName,
  'pieces': value.pieces,
  'print_minutes': value.printMinutes,
  'preparation_minutes': value.preparationMinutes,
  'finishing_minutes': value.finishingMinutes,
  'assembly_minutes': value.assemblyMinutes,
  'failure_rate_percent': value.failureRate.value,
  'extra_costs': value.extraCosts.value,
  'extra_costs_description': value.extraCostsDescription,
};

/// `p_product` de `create_product` e `update_product`. A ordem importa: os
/// dados técnicos e as taxas do produto vencem os da composição.
Map<String, Object?> productParams(ProductInput value) => {
  if (value.costing case final costing?) ...costingParams(costing),
  if (value.technical case final technical?) ..._technicalParams(technical),
  ..._feesParams(value.fees),
  ...detailsParams(value.details),
  'simulation_id': value.simulationId,
  'cost_origin': _origins[value.costOrigin],
  'unit_cost': value.unitCost.value,
  'suggested_price': value.suggestedPrice?.value,
};

/// `p_materials` de `create_product` e `update_product`.
List<Map<String, Object?>> productMaterialParams(ProductInput value) {
  if (value.costing case final costing?) return costingMaterialParams(costing);
  return [
    for (final line
        in value.technical?.materials ?? const <TechnicalMaterial>[])
      {
        'material_type_id': line.materialTypeId,
        'material_name': line.materialName,
        'filament_roll_id': line.rollId,
        'roll_label': line.rollLabel,
        'weight_g': line.weight.value,
        'cost_per_kg': line.costPerKg?.value,
      },
  ];
}

/// `p_product` de `recalculate_product`. Sem preço, o padrão é mantido; a
/// descrição dos outros custos não é enviada.
Map<String, Object?> recalculationParams(
  CostingSnapshot costing,
  Decimal? salePrice,
) => {...costingParams(costing), 'sale_price': salePrice?.value};
