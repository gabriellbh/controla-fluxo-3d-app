// Linha do banco <-> entidade e colunas. Decimais como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/settings.dart';

Decimal? _decimal(Object? text) =>
    text == null ? null : Decimal(text as String);

Settings toSettings(Map<String, dynamic> row) => Settings(
  info: recordInfo(row),
  energy: (
    tariff: _decimal(row['energy_tariff']),
    updatedOn: row['energy_tariff_updated_on'] as String?,
    notes: row['energy_notes'] as String?,
  ),
  maintenance: (
    mode: MaintenanceMode.values.byName(row['maintenance_mode'] as String),
    costPerHour: _decimal(row['maintenance_cost_per_hour']),
    monthlyBudget: _decimal(row['maintenance_monthly_budget']),
    monthlyHours: row['maintenance_monthly_hours'] as int?,
  ),
  labor: (costPerHour: _decimal(row['labor_cost_per_hour'])),
  production: (failureRate: Decimal(row['failure_rate_percent'] as String)),
);

Map<String, Object?> energyValues(EnergyInput input) => {
  'energy_tariff': input.tariff?.value,
  'energy_tariff_updated_on': input.updatedOn,
  'energy_notes': input.notes,
};

Map<String, Object?> maintenanceValues(MaintenanceInput input) => {
  'maintenance_mode': input.mode.name,
  'maintenance_cost_per_hour': input.costPerHour?.value,
  'maintenance_monthly_budget': input.monthlyBudget?.value,
  'maintenance_monthly_hours': input.monthlyHours,
};

Map<String, Object?> laborValues(LaborInput input) => {
  'labor_cost_per_hour': input.costPerHour?.value,
};

Map<String, Object?> productionValues(ProductionInput input) => {
  'failure_rate_percent': input.failureRate.value,
};
