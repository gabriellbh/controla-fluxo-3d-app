// Linha do banco <-> entidade e parâmetros. Decimais como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/printer.dart';

Decimal? _decimal(Object? text) =>
    text == null ? null : Decimal(text as String);

List<MaterialPower> _powers(Map<String, dynamic> row) => [
  for (final power in (row['powers'] as List).cast<Map<String, dynamic>>())
    (
      materialTypeId: power['material_type_id'] as String,
      materialName: (power['material'] as Map)['name'] as String,
      power: Decimal(power['power_w'] as String),
    ),
];

PrinterOption toPrinterOption(Map<String, dynamic> row) => PrinterOption(
  id: row['id'] as String,
  name: row['name'] as String,
  isDefault: row['is_default'] as bool,
  purchasePrice: _decimal(row['purchase_price']),
  lifespanHours: row['lifespan_hours'] as int?,
  defaultPower: _decimal(row['default_power_w']),
  maintenanceCostPerHour: _decimal(row['maintenance_cost_per_hour']),
  materialPowers: _powers(row),
);

PrinterSummary toPrinterSummary(Map<String, dynamic> row) => PrinterSummary(
  id: row['id'] as String,
  name: row['name'] as String,
  manufacturer: row['manufacturer'] as String?,
  model: row['model'] as String?,
  purchasePrice: _decimal(row['purchase_price']),
  lifespanHours: row['lifespan_hours'] as int?,
  defaultPower: _decimal(row['default_power_w']),
  isDefault: row['is_default'] as bool,
  isArchived: row['is_archived'] as bool,
);

Printer toPrinter(Map<String, dynamic> row) => Printer(
  info: recordInfo(row),
  name: row['name'] as String,
  manufacturer: row['manufacturer'] as String?,
  model: row['model'] as String?,
  purchasePrice: _decimal(row['purchase_price']),
  lifespanHours: row['lifespan_hours'] as int?,
  defaultPower: _decimal(row['default_power_w']),
  maxPower: _decimal(row['max_power_w']),
  standbyPower: _decimal(row['standby_power_w']),
  maintenanceCostPerHour: _decimal(row['maintenance_cost_per_hour']),
  notes: row['notes'] as String?,
  materialPowers: _powers(row),
  isDefault: row['is_default'] as bool,
  isArchived: row['is_archived'] as bool,
  hasEstimatedPower: row['has_estimated_power'] as bool,
);

/// Parâmetros de `create_printer` e `update_printer`. **Todos** vão: omitido
/// significa vazio.
Map<String, Object?> printerParams(PrinterInput input) => {
  'p_name': input.name,
  'p_manufacturer': input.manufacturer,
  'p_model': input.model,
  'p_purchase_price': input.purchasePrice?.value,
  'p_lifespan_hours': input.lifespanHours,
  'p_default_power_w': input.defaultPower?.value,
  'p_max_power_w': input.maxPower?.value,
  'p_standby_power_w': input.standbyPower?.value,
  'p_maintenance_cost_per_hour': input.maintenanceCostPerHour?.value,
  'p_notes': input.notes,
  'p_material_powers': [
    for (final item in input.materialPowers)
      {'material_type_id': item.materialTypeId, 'power_w': item.power.value},
  ],
};
