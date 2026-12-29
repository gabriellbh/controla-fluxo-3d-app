import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/settings/data/settings_dto.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String value) => Decimal(value);

MaintenanceInput maintenance({
  MaintenanceMode mode = MaintenanceMode.direct,
  String? costPerHour,
  String? budget,
  int? hours,
}) => (
  mode: mode,
  costPerHour: costPerHour == null ? null : d(costPerHour),
  monthlyBudget: budget == null ? null : d(budget),
  monthlyHours: hours,
);

const EnergyInput noEnergy = (tariff: null, updatedOn: null, notes: null);

void main() {
  group('manutenção geral', () {
    test('CA-M006-01: R\$ 60,00 em 300 h são R\$ 0,20/h', () {
      expect(budgetPerHour(d('60.00'), 300), d('0.2'));
    });

    test('RF-M006-03: a divisão tem 10 casas', () {
      expect(budgetPerHour(d('1'), 3), d('0.3333333333'));
    });

    test('RN-006-01: orçamento zero é valor', () {
      expect(budgetPerHour(d('0.00'), 300), d('0'));
    });

    test('CA-M006-01: sem os dois valores, ou com 0 h, não há custo', () {
      expect(budgetPerHour(null, 300), isNull);
      expect(budgetPerHour(d('60'), null), isNull);
      expect(budgetPerHour(d('60'), 0), isNull);
    });

    test('RN-006-10: vale o valor do modo escolhido', () {
      MaintenanceInput both(MaintenanceMode mode) =>
          maintenance(mode: mode, costPerHour: '0.5', budget: '60', hours: 300);

      expect(generalMaintenance(both(MaintenanceMode.direct)), d('0.5'));
      expect(generalMaintenance(both(MaintenanceMode.budget)), d('0.2'));
      expect(
        generalMaintenance(
          maintenance(mode: MaintenanceMode.budget, costPerHour: '0.5'),
        ),
        isNull,
      );
    });
  });

  group('resolveMaintenance', () {
    final general = maintenance(costPerHour: '0.2000');

    test('CA-M006-08: a manutenção da impressora prevalece', () {
      expect(resolveMaintenance(d('0.3000'), general), (
        costPerHour: d('0.3000'),
        source: MaintenanceSource.printer,
      ));
    });

    test('RN-006-01: zero na impressora também prevalece', () {
      expect(resolveMaintenance(d('0'), general), (
        costPerHour: d('0'),
        source: MaintenanceSource.printer,
      ));
    });

    test('RN-006-01: sem valor na impressora, usa a geral nos dois modos', () {
      expect(resolveMaintenance(null, general), (
        costPerHour: d('0.2000'),
        source: MaintenanceSource.general,
      ));
      expect(
        resolveMaintenance(
          null,
          maintenance(mode: MaintenanceMode.budget, budget: '60', hours: 300),
        ),
        (costPerHour: d('0.2'), source: MaintenanceSource.general),
      );
    });

    test('RN-006-02: sem nenhuma manutenção, fica pendente', () {
      expect(resolveMaintenance(null, maintenance()), isNull);
    });
  });

  group('pendingItems', () {
    final energy = (
      tariff: d('0'),
      updatedOn: '2026-12-01',
      notes: null as String?,
    );
    final cost = maintenance(costPerHour: '0');
    final labor = (costPerHour: d('0') as Decimal?);

    test('RF-M006-01: instalação nova tem as quatro pendências', () {
      expect(
        pendingItems(
          energy: noEnergy,
          maintenance: maintenance(),
          labor: (costPerHour: null),
          defaultChannel: (isConfigured: false),
        ),
        PendingItem.values,
      );
    });

    test('RF-M006-01: zero conta como configurado', () {
      expect(
        pendingItems(
          energy: energy,
          maintenance: cost,
          labor: labor,
          defaultChannel: (isConfigured: true),
        ),
        isEmpty,
      );
    });

    test('RF-M006-01: canal padrão ausente é pendência', () {
      expect(pendingItems(energy: energy, maintenance: cost, labor: labor), [
        PendingItem.defaultChannel,
      ]);
    });

    test('RN-M006-02: sem saber o padrão, o canal fica de fora', () {
      expect(
        pendingItems(
          energy: energy,
          maintenance: cost,
          labor: labor,
          checkChannel: false,
        ),
        isEmpty,
      );
    });

    test('RF-M006-01: só o item em falta', () {
      List<PendingItem> missing({
        EnergyInput? e,
        MaintenanceInput? m,
        LaborInput? l,
      }) => pendingItems(
        energy: e ?? energy,
        maintenance: m ?? cost,
        labor: l ?? labor,
        defaultChannel: (isConfigured: true),
      );

      expect(missing(e: noEnergy), [PendingItem.tariff]);
      expect(missing(m: maintenance()), [PendingItem.maintenance]);
      expect(missing(l: (costPerHour: null)), [PendingItem.labor]);
    });
  });

  group('suggestTariffDate', () {
    final EnergyInput saved = (
      tariff: d('0.950000'),
      updatedOn: '2026-12-01',
      notes: null,
    );
    const today = '2026-12-24';
    ParsedDecimal typed(String? value) =>
        ParsedDecimal(value == null ? null : d(value));

    test('CA-M006-07: mudar o valor sugere hoje', () {
      expect(suggestTariffDate(typed('1.02'), saved, today), today);
      expect(suggestTariffDate(typed('1'), noEnergy, today), today);
    });

    test('CA-M006-07: voltar ao valor salvo restaura a data salva', () {
      expect(suggestTariffDate(typed('0.95'), saved, today), '2026-12-01');
    });

    test('CA-M006-07: apagar o valor apaga a data', () {
      expect(suggestTariffDate(typed(null), saved, today), isNull);
    });

    test('RN-006-09: valor inválido não muda a data salva', () {
      expect(
        suggestTariffDate(const ParseError(ParseFailure.invalid), saved, today),
        '2026-12-01',
      );
    });
  });

  test('CA-M006-03: cada categoria leva só as próprias colunas', () {
    expect(energyValues(noEnergy).keys, [
      'energy_tariff',
      'energy_tariff_updated_on',
      'energy_notes',
    ]);
    expect(maintenanceValues(maintenance()).keys, [
      'maintenance_mode',
      'maintenance_cost_per_hour',
      'maintenance_monthly_budget',
      'maintenance_monthly_hours',
    ]);
    expect(laborValues((costPerHour: null)).keys, ['labor_cost_per_hour']);
    expect(productionValues((failureRate: d('5'))).keys, [
      'failure_rate_percent',
    ]);
  });
}
