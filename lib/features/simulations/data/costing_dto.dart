// Colunas do retrato de custo, iguais em `simulations` e em `products` (M010).
// Os decimais chegam e saem como texto.
import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import '../../pricing/domain/batch_cost.dart';
import '../../pricing/domain/pricing.dart';
import '../../settings/domain/settings_rules.dart';
import '../domain/simulation.dart';

/// As colunas `numeric`: lidas com `::text`.
const costingDecimalColumns = [
  'average_power_w',
  'energy_tariff',
  'printer_price',
  'maintenance_cost_per_hour',
  'labor_cost_per_hour',
  'failure_rate_percent',
  'packaging_per_piece',
  'extra_costs',
  'commission_percent',
  'tax_percent',
  'fixed_fee',
  'margin_percent',
  'markup_percent',
  'material_cost',
  'energy_cost',
  'depreciation_cost',
  'maintenance_cost',
  'failure_reserve_cost',
  'labor_cost',
  'packaging_cost',
  'extras_cost',
  'total_cost',
  'unit_cost',
  'total_weight_g',
  'energy_kwh',
  'cost_per_gram',
  'cost_per_hour',
  'minimum_price',
  'suggested_price',
  'unit_fees',
  'unit_profit',
  'net_margin_percent',
];

const _otherColumns = [
  'printer_id',
  'printer_name',
  'pieces',
  'print_minutes',
  'printer_lifespan_hours',
  'maintenance_source',
  'preparation_minutes',
  'finishing_minutes',
  'assembly_minutes',
  'sales_channel_id',
  'sales_channel_name',
  'fixed_fee_basis',
  'units_per_order',
  'price_mode',
  'adjusted_fields',
  'rules_version',
];

const materialColumns =
    'position, material_type_id, material_name, filament_roll_id, roll_label, '
    'weight_g::text, cost_per_kg::text';

/// O que o `select` do detalhe pede do retrato.
final costingSelect = [
  ..._otherColumns,
  for (final column in costingDecimalColumns) '$column::text',
].join(', ');

const _adjusted = {
  AdjustedField.averagePower: 'average_power',
  AdjustedField.packaging: 'packaging',
  AdjustedField.failureRate: 'failure_rate',
  AdjustedField.commission: 'commission',
  AdjustedField.tax: 'tax',
  AdjustedField.fixedFee: 'fixed_fee',
  AdjustedField.fixedFeeBasis: 'fixed_fee_basis',
  AdjustedField.margin: 'margin',
};

const _sources = {
  MaintenanceSource.printer: 'printer',
  MaintenanceSource.general: 'general',
};
const _bases = {
  FixedFeeBasis.perUnit: 'per_unit',
  FixedFeeBasis.perOrder: 'per_order',
};
const _modes = {PriceMode.margin: 'margin', PriceMode.markup: 'markup'};

const _components = {
  CostComponent.material: 'material_cost',
  CostComponent.energy: 'energy_cost',
  CostComponent.depreciation: 'depreciation_cost',
  CostComponent.maintenance: 'maintenance_cost',
  CostComponent.failureReserve: 'failure_reserve_cost',
  CostComponent.labor: 'labor_cost',
  CostComponent.packaging: 'packaging_cost',
  CostComponent.extras: 'extras_cost',
};

K _keyOf<K>(Map<K, String> map, Object? value) =>
    map.entries.firstWhere((entry) => entry.value == value).key;

Decimal? readDecimalColumn(Object? text) =>
    text == null ? null : Decimal(text as String);

/// O retrato como colunas, sem os textos.
Map<String, Object?> costingParams(CostingSnapshot value) {
  final suggested = value.quote.suggested;
  return {
    'printer_id': value.printerId,
    'printer_name': value.printerName,
    'pieces': value.pieces,
    'print_minutes': value.printMinutes,
    'average_power_w': value.averagePower.value,
    'energy_tariff': value.energyTariff.value,
    'printer_price': value.printerPrice.value,
    'printer_lifespan_hours': value.printerLifespanHours,
    'maintenance_cost_per_hour': value.maintenanceCostPerHour.value,
    'maintenance_source': _sources[value.maintenanceSource],
    'preparation_minutes': value.preparationMinutes,
    'finishing_minutes': value.finishingMinutes,
    'assembly_minutes': value.assemblyMinutes,
    'labor_cost_per_hour': value.laborCostPerHour?.value,
    'failure_rate_percent': value.failureRate.value,
    'packaging_per_piece': value.packagingPerPiece.value,
    'extra_costs': value.extraCosts.value,
    'sales_channel_id': value.channelId,
    'sales_channel_name': value.channelName,
    'commission_percent': value.commission.value,
    'tax_percent': value.tax.value,
    'fixed_fee': value.fixedFee.value,
    'fixed_fee_basis': _bases[value.fixedFeeBasis],
    'units_per_order': value.unitsPerOrder,
    'price_mode': _modes[value.priceMode],
    'margin_percent': value.margin?.value,
    'markup_percent': value.markup?.value,
    'adjusted_fields': [
      for (final field in value.adjustedFields) _adjusted[field],
    ],
    'rules_version': value.rulesVersion,
    for (final MapEntry(key: component, value: column) in _components.entries)
      column: value.cost.components[component]!.amount.value,
    'total_cost': value.cost.total.value,
    'unit_cost': value.cost.unitCost.value,
    'total_weight_g': value.totalWeight.value,
    'energy_kwh': value.cost.energyKwh.value,
    'cost_per_gram': value.cost.costPerGram.value,
    'cost_per_hour': value.cost.costPerHour.value,
    'minimum_price': value.quote.minimum.value,
    'suggested_price': suggested.price.value,
    'unit_fees': suggested.fees.value,
    'unit_profit': suggested.profit.value,
    'net_margin_percent': suggested.netMargin?.value,
  };
}

List<Map<String, Object?>> costingMaterialParams(CostingSnapshot value) => [
  for (final line in value.materials)
    {
      'material_type_id': line.materialTypeId,
      'material_name': line.materialName,
      'filament_roll_id': line.rollId,
      'roll_label': line.rollLabel,
      'weight_g': line.weight.value,
      'cost_per_kg': line.costPerKg.value,
    },
];

/// Lê o retrato salvo. Só a participação é derivada.
CostingSnapshot toCostingSnapshot(Map<String, dynamic> row) {
  Decimal required(String column) => Decimal(row[column] as String);
  Decimal? optional(String column) => readDecimalColumn(row[column]);
  final total = required('total_cost');
  final profit = required('unit_profit');
  final basis = row['fixed_fee_basis'];
  final materials = (row['materials'] as List).cast<Map<String, dynamic>>()
    ..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));

  return CostingSnapshot(
    printerId: row['printer_id'] as String,
    printerName: row['printer_name'] as String,
    pieces: row['pieces'] as int,
    printMinutes: row['print_minutes'] as int,
    averagePower: required('average_power_w'),
    energyTariff: required('energy_tariff'),
    printerPrice: required('printer_price'),
    printerLifespanHours: row['printer_lifespan_hours'] as int,
    maintenanceCostPerHour: required('maintenance_cost_per_hour'),
    maintenanceSource: _keyOf(_sources, row['maintenance_source']),
    preparationMinutes: row['preparation_minutes'] as int,
    finishingMinutes: row['finishing_minutes'] as int,
    assemblyMinutes: row['assembly_minutes'] as int,
    laborCostPerHour: optional('labor_cost_per_hour'),
    failureRate: required('failure_rate_percent'),
    packagingPerPiece: required('packaging_per_piece'),
    extraCosts: required('extra_costs'),
    channelId: row['sales_channel_id'] as String,
    channelName: row['sales_channel_name'] as String,
    commission: required('commission_percent'),
    tax: required('tax_percent'),
    fixedFee: required('fixed_fee'),
    fixedFeeBasis: basis == null ? null : _keyOf(_bases, basis),
    unitsPerOrder: row['units_per_order'] as int?,
    priceMode: _keyOf(_modes, row['price_mode']),
    margin: optional('margin_percent'),
    markup: optional('markup_percent'),
    // Marca que este aplicativo não conhece é ignorada.
    adjustedFields: [
      for (final column in row['adjusted_fields'] as List)
        for (final entry in _adjusted.entries)
          if (entry.value == column) entry.key,
    ],
    rulesVersion: row['rules_version'] as int,
    materials: [
      for (final line in materials)
        (
          materialTypeId: line['material_type_id'] as String,
          materialName: line['material_name'] as String,
          rollId: line['filament_roll_id'] as String?,
          rollLabel: line['roll_label'] as String?,
          weight: Decimal(line['weight_g'] as String),
          costPerKg: Decimal(line['cost_per_kg'] as String),
        ),
    ],
    totalWeight: required('total_weight_g'),
    cost: (
      components: {
        for (final MapEntry(key: component, value: column)
            in _components.entries)
          component: (
            amount: required(column),
            share: componentShare(required(column), total),
          ),
      },
      total: total,
      unitCost: required('unit_cost'),
      energyKwh: required('energy_kwh'),
      costPerGram: required('cost_per_gram'),
      costPerHour: required('cost_per_hour'),
    ),
    quote: (
      minimum: required('minimum_price'),
      suggested: (
        price: required('suggested_price'),
        fees: required('unit_fees'),
        profit: profit,
        netMargin: optional('net_margin_percent'),
        isLoss: compareDecimals(profit, Decimal('0')) < 0,
      ),
    ),
  );
}
