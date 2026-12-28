// Linha do banco <-> entidade. Os decimais chegam e saem como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/material_type.dart';

Decimal? readDecimal(Object? text) =>
    text == null ? null : Decimal(text as String);

/// A contagem vem como `[{count: n}]`.
int? _count(Object? rows) => rows is List && rows.isNotEmpty
    ? (rows.first as Map)['count'] as int
    : null;

MaterialTypeSummary toMaterialTypeSummary(Map<String, dynamic> row) =>
    MaterialTypeSummary(
      id: row['id'] as String,
      name: row['name'] as String,
      defaultCostPerKg: readDecimal(row['default_cost_per_kg']),
      defaultCostUpdatedAt: row['default_cost_updated_at'] as String?,
      activeRolls: _count(row['active']),
      archivedRolls: _count(row['archived']),
    );

MaterialType toMaterialType(Map<String, dynamic> row) => MaterialType(
  info: recordInfo(row),
  name: row['name'] as String,
  defaultCostPerKg: readDecimal(row['default_cost_per_kg']),
  defaultCostUpdatedAt: row['default_cost_updated_at'] as String?,
);

Map<String, Object?> materialTypeValues(MaterialTypeInput input) => {
  'name': input.name,
  'default_cost_per_kg': input.defaultCostPerKg?.value,
};
