// Linha do banco <-> simulação.
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/simulation.dart';
import 'costing_dto.dart';

const simulationStatuses = {
  SimulationStatus.underReview: 'under_review',
  SimulationStatus.approved: 'approved',
};

SimulationStatus _status(Object? value) =>
    simulationStatuses.entries.firstWhere((e) => e.value == value).key;

SimulationSummary toSimulationSummary(Map<String, dynamic> row) =>
    SimulationSummary(
      id: row['id'] as String,
      name: row['name'] as String,
      createdAt: row['created_at'] as String,
      status: _status(row['status']),
      unitCost: readDecimalColumn(row['unit_cost'])!,
      suggestedPrice: readDecimalColumn(row['suggested_price'])!,
      printerName: row['printer_name'] as String,
      channelName: row['sales_channel_name'] as String,
      pieces: row['pieces'] as int,
      netMargin: readDecimalColumn(row['net_margin_percent']),
    );

Simulation toSimulation(Map<String, dynamic> row) => Simulation(
  info: recordInfo(row),
  snapshot: SimulationSnapshot(
    details: (
      name: row['name'] as String,
      description: row['description'] as String?,
      notes: row['notes'] as String?,
      extraCostsDescription: row['extra_costs_description'] as String?,
      status: _status(row['status']),
    ),
    costing: toCostingSnapshot(row),
  ),
);

/// `p_simulation` de `create_simulation`.
Map<String, Object?> simulationParams(SimulationSnapshot value) => {
  'name': value.details.name,
  'description': value.details.description,
  'notes': value.details.notes,
  'status': simulationStatuses[value.details.status],
  'extra_costs_description': value.details.extraCostsDescription,
  ...costingParams(value.costing),
};

/// `p_materials` de `create_simulation`.
List<Map<String, Object?>> materialParams(SimulationSnapshot value) =>
    costingMaterialParams(value.costing);
