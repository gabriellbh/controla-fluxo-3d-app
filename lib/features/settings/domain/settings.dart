import '../../../core/decimal.dart';
import '../../../core/records.dart';

enum MaintenanceMode { direct, budget }

typedef EnergyInput = ({
  Decimal? tariff,

  /// Data sem hora (`AAAA-MM-DD`); preenchida quando há valor.
  String? updatedOn,
  String? notes,
});

typedef MaintenanceInput = ({
  MaintenanceMode mode,
  Decimal? costPerHour,
  Decimal? monthlyBudget,
  int? monthlyHours,
});

typedef LaborInput = ({Decimal? costPerHour});

typedef ProductionInput = ({Decimal failureRate});

/// A única linha de parâmetros do negócio.
final class Settings {
  const Settings({
    required this.info,
    required this.energy,
    required this.maintenance,
    required this.labor,
    required this.production,
  });

  final RecordInfo info;
  final EnergyInput energy;
  final MaintenanceInput maintenance;
  final LaborInput labor;
  final ProductionInput production;
}
