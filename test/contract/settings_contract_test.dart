// Parâmetros contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/settings/data/settings_datasource.dart';
import 'package:controla_fluxo_3d/features/settings/data/settings_dto.dart';
import 'package:controla_fluxo_3d/features/settings/data/settings_repository_impl.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late SettingsRepository repository;
  late Settings original;
  final changes = RecordChanges();
  final published = <RecordChange>[];

  setUpAll(() async {
    client = await contractClient();
    changes.of('settings').listen(published.add);
    repository = SettingsRepositoryImpl(
      SettingsDatasource(client),
      changes,
      SessionSignals(),
    );
    original = await repository.get();
  });

  // A linha é uma só: volta a como estava.
  tearDownAll(() async {
    await client
        .from('app_settings')
        .update({
          ...energyValues(original.energy),
          ...maintenanceValues(original.maintenance),
          ...laborValues(original.labor),
          ...productionValues(original.production),
        })
        .eq('id', original.info.id);
    await client.dispose();
  });

  Future<RecordTarget> target() async => (await repository.get()).info.target;

  test('RF-M006-02: grava e lê cada categoria', () async {
    await repository.saveEnergy(await target(), (
      tariff: Decimal('0.123456'),
      updatedOn: '2026-12-01',
      notes: 'conta de luz',
    ));
    await repository.saveMaintenance(await target(), (
      mode: MaintenanceMode.budget,
      costPerHour: Decimal('0.2500'),
      monthlyBudget: Decimal('60.00'),
      monthlyHours: 300,
    ));
    await repository.saveLabor(await target(), (costPerHour: Decimal('30.00')));
    await repository.saveProduction(await target(), (
      failureRate: Decimal('5.50'),
    ));

    final saved = await repository.get();
    expect(saved.energy, (
      tariff: Decimal('0.123456'),
      updatedOn: '2026-12-01',
      notes: 'conta de luz',
    ));
    expect(saved.maintenance, (
      mode: MaintenanceMode.budget,
      costPerHour: Decimal('0.2500'),
      monthlyBudget: Decimal('60.00'),
      monthlyHours: 300,
    ));
    expect(saved.labor, (costPerHour: Decimal('30.00')));
    expect(saved.production, (failureRate: Decimal('5.50')));
    expect(saved.info.updatedBy, 'Contract Test');
    await pumpEventQueue();
    expect(published.where((c) => c.id == saved.info.id), hasLength(4));
  });

  test(
    'CA-M006-03: versão antiga é conflito, mesmo em outra categoria',
    () async {
      final old = await target();
      await repository.saveEnergy(old, (
        tariff: Decimal('1.000000'),
        updatedOn: '2026-12-01',
        notes: null,
      ));
      final before = await repository.get();
      await expectLater(
        repository.saveLabor(old, (costPerHour: Decimal('99.00'))),
        throwsCode('conflict'),
      );
      expect((await repository.get()).labor, before.labor);

      // Só as próprias colunas: o resto continua.
      await repository.saveLabor(before.info.target, (
        costPerHour: Decimal('31.00'),
      ));
      final after = await repository.get();
      expect(after.energy, before.energy);
      expect(after.maintenance, before.maintenance);
      expect(after.production, before.production);
    },
  );

  test('CA-M006-05: trocar o modo mantém os valores do outro', () async {
    await repository.saveMaintenance(await target(), (
      mode: MaintenanceMode.direct,
      costPerHour: Decimal('0.2500'),
      monthlyBudget: Decimal('60.00'),
      monthlyHours: 300,
    ));
    final saved = (await repository.get()).maintenance;
    expect(saved.mode, MaintenanceMode.direct);
    expect(saved.monthlyBudget, Decimal('60.00'));
    expect(saved.monthlyHours, 300);
  });

  test('RN-006-09: tarifa sem data é recusada pelo banco', () async {
    await expectLater(
      repository.saveEnergy(await target(), (
        tariff: Decimal('1'),
        updatedOn: null,
        notes: null,
      )),
      throwsCode('unknown'),
    );
  });
}
