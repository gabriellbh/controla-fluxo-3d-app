/// Porte de `settingsRules.ts` do web. Zero é valor; só `null` é ausência.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import 'settings.dart';

Decimal? budgetPerHour(Decimal? budget, int? hours) {
  if (budget == null || hours == null || hours <= 0) return null;
  return divideDecimals(budget, Decimal('$hours'));
}

/// Valor por hora do modo escolhido.
Decimal? generalMaintenance(MaintenanceInput maintenance) =>
    switch (maintenance.mode) {
      MaintenanceMode.direct => maintenance.costPerHour,
      MaintenanceMode.budget => budgetPerHour(
        maintenance.monthlyBudget,
        maintenance.monthlyHours,
      ),
    };

enum MaintenanceSource { printer, general }

typedef ResolvedMaintenance = ({Decimal costPerHour, MaintenanceSource source});

/// A da impressora, se preenchida; senão, a geral (RN-006-01). `null`:
/// pendente.
ResolvedMaintenance? resolveMaintenance(
  Decimal? printerCost,
  MaintenanceInput maintenance,
) {
  if (printerCost != null) {
    return (costPerHour: printerCost, source: MaintenanceSource.printer);
  }
  final general = generalMaintenance(maintenance);
  return general == null
      ? null
      : (costPerHour: general, source: MaintenanceSource.general);
}

enum PendingItem { tariff, maintenance, labor, defaultChannel }

/// O que ainda falta configurar para simular (spec §6). Sem [checkChannel],
/// o canal padrão fica de fora: ainda não se sabe qual é.
List<PendingItem> pendingItems({
  required EnergyInput energy,
  required MaintenanceInput maintenance,
  required LaborInput labor,
  ({bool isConfigured})? defaultChannel,
  bool checkChannel = true,
}) => [
  if (energy.tariff == null) PendingItem.tariff,
  if (generalMaintenance(maintenance) == null) PendingItem.maintenance,
  if (labor.costPerHour == null) PendingItem.labor,
  if (checkChannel && defaultChannel?.isConfigured != true)
    PendingItem.defaultChannel,
];

/// Data que acompanha o valor digitado, enquanto a pessoa não a editar
/// (RN-006-09).
String? suggestTariffDate(
  ParseResult current,
  EnergyInput saved,
  String today,
) {
  switch (current) {
    case ParseError():
      return saved.updatedOn;
    case ParsedDecimal(value: null):
      return null;
    case ParsedDecimal(:final value?):
      final unchanged =
          saved.tariff != null && compareDecimals(value, saved.tariff!) == 0;
      return unchanged ? saved.updatedOn : today;
  }
}
