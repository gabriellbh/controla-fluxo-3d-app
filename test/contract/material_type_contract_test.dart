// Tipos de material contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/domain/material_type_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late MaterialTypeRepository repository;
  final changes = RecordChanges();
  final published = <RecordChange>[];
  final created = <String>[];
  final name = 'contract-${Random().nextInt(1 << 32)}';

  setUpAll(() async {
    client = await contractClient();
    changes.of('materialType').listen(published.add);
    repository = MaterialTypeRepositoryImpl(
      MaterialTypeDatasource(client),
      changes,
      SessionSignals(),
    );
  });

  tearDownAll(() async {
    for (final id in created) {
      await client.from('filament_rolls').delete().eq('material_type_id', id);
      await client.from('material_types').delete().eq('id', id);
    }
    await client.dispose();
  });

  Future<String> create(String suffix, [String? cost]) async {
    final id = await repository.create((
      name: '$name $suffix',
      defaultCostPerKg: cost == null ? null : Decimal(cost),
    ));
    created.add(id);
    return id;
  }

  Future<void> insertRoll(String type, {bool archived = false}) =>
      client.from('filament_rolls').insert({
        'material_type_id': type,
        'net_weight_g': '1000.00',
        'purchase_price': '100.00',
        'is_archived': archived,
      });

  test('RF-M005-06: cria, lê e publica a mudança', () async {
    final id = await create('a', '123456789.123456');
    final type = await repository.find(id);

    expect(type.name, '$name a');
    expect(type.defaultCostPerKg, Decimal('123456789.123456'));
    expect(type.defaultCostUpdatedAt, isNotNull);
    expect(type.info.version, 1);
    expect(type.info.createdBy, 'Contract Test');
    await pumpEventQueue();
    expect(published, contains((entity: 'materialType', id: id)));
  });

  test('RN-M005-01: renomear não muda a data do custo', () async {
    final id = await create('b', '10.000000');
    final before = await repository.find(id);
    await repository.update(before.info.target, (
      name: '$name b2',
      defaultCostPerKg: before.defaultCostPerKg,
    ));
    final after = await repository.find(id);

    expect(after.name, '$name b2');
    expect(after.info.version, 2);
    expect(after.defaultCostUpdatedAt, before.defaultCostUpdatedAt);

    await repository.setDefaultCost(after.info.target, Decimal('11.5'));
    final changed = await repository.find(id);
    expect(changed.defaultCostPerKg, Decimal('11.500000'));
    expect(changed.defaultCostUpdatedAt, isNot(before.defaultCostUpdatedAt));
  });

  test('CA-M003-03: versão antiga é conflito; inexistente, excluído', () async {
    final id = await create('c');
    final type = await repository.find(id);
    final input = (name: '$name c2', defaultCostPerKg: null);
    await repository.update(type.info.target, input);

    await expectLater(
      repository.update(type.info.target, input),
      throwsCode('conflict'),
    );
    await repository.remove(id);
    await expectLater(
      repository.update((id: id, version: 2), input),
      throwsCode('notFound'),
    );
    await expectLater(repository.find(id), throwsCode('notFound'));
    await expectLater(repository.remove(id), throwsCode('notFound'));
  });

  test('RF-M005-06: nome repetido, sem diferenciar maiúsculas', () async {
    await create('d');
    await expectLater(
      repository.create((name: '$name D', defaultCostPerKg: null)),
      throwsCode('duplicate'),
    );
  });

  test('RF-M005-06: tipo com rolo, mesmo arquivado, não é excluído', () async {
    final id = await create('e');
    await insertRoll(id, archived: true);
    await expectLater(repository.remove(id), throwsCode('inUse'));
  });

  test('RF-M005-06: lista por nome, com busca e contagem (PM7)', () async {
    final id = await create('f', '5');
    await insertRoll(id);
    await insertRoll(id);
    await insertRoll(id, archived: true);

    final page = await repository.list((
      page: 1,
      size: 50,
      search: '$name f',
      filters: const NoFilters(),
    ));
    expect(page.total, 1);
    final row = page.items.single;
    expect(row.id, id);
    expect(row.defaultCostPerKg, Decimal('5.000000'));
    expect((row.activeRolls, row.archivedRolls), (2, 1));

    final options = await repository.options();
    expect(options, contains((id: id, name: '$name f')));
    final names = options.map((o) => o.name.toLowerCase()).toList();
    expect(names.length, greaterThanOrEqualTo(4));
  });
}
