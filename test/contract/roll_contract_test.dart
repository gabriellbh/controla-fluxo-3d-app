// Rolos contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll_repository.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late RollRepository repository;
  final changes = RecordChanges();
  final published = <RecordChange>[];
  final tag = 'ct${Random().nextInt(1 << 32)}';
  late String type;
  late String otherType;

  setUpAll(() async {
    client = await contractClient();
    changes.of('roll').listen(published.add);
    repository = RollRepositoryImpl(
      RollDatasource(client),
      changes,
      SessionSignals(),
    );
    Future<String> insertType(String name) async =>
        (await client
                .from('material_types')
                .insert({'name': name})
                .select('id')
                .single())['id']
            as String;
    type = await insertType('$tag A');
    otherType = await insertType('$tag B');
  });

  tearDownAll(() async {
    for (final id in [type, otherType]) {
      await client.from('filament_rolls').delete().eq('material_type_id', id);
      await client.from('material_types').delete().eq('id', id);
    }
    await client.dispose();
  });

  RollInput input({
    String? material,
    String brand = 'Voolt',
    String? color = 'Preto',
    String weight = '1000.00',
    String price = '100.00',
    String shipping = '0.00',
    String? date,
  }) => (
    materialTypeId: material ?? type,
    brand: '$tag $brand',
    color: color,
    netWeight: Decimal(weight),
    purchasePrice: Decimal(price),
    shippingCost: Decimal(shipping),
    purchaseDate: date,
    notes: null,
  );

  Future<List<String>> brands({
    RollFilters filters = const RollFilters(),
    String? search,
  }) async {
    final page = await repository.list((
      page: 1,
      size: 50,
      search: search ?? tag,
      filters: filters,
    ));
    return [
      for (final roll in page.items) roll.brand!.substring(tag.length + 1),
    ];
  }

  test('CA-M005-08: cria, lê e edita com os mesmos valores', () async {
    final id = await repository.create(
      input(weight: '750.00', shipping: '10.00', date: '2026-03-01'),
    );
    final roll = await repository.find(id);
    expect(roll.cost, (
      netWeight: Decimal('750.00'),
      purchasePrice: Decimal('100.00'),
      shippingCost: Decimal('10.00'),
    ));
    expect((roll.brand, roll.color), ('$tag Voolt', 'Preto'));
    expect(roll.purchaseDate, '2026-03-01');
    expect(roll.material, (
      id: type,
      name: '$tag A',
      version: 1,
      defaultCostPerKg: null,
    ));
    expect(roll.info.createdBy, 'Contract Test');

    await repository.update(roll.info.target, input(color: null));
    final edited = await repository.find(id);
    expect(
      (edited.color, edited.purchaseDate, edited.info.version),
      (null, null, 2),
    );
    await pumpEventQueue();
    expect(published.where((c) => c.id == id), hasLength(2));
    await repository.remove(id);
  });

  test('CA-M005-03: a cópia do custo grava 133.333333', () async {
    final id = await repository.create(input(weight: '750.00'));
    final roll = await repository.find(id);
    await client
        .from('material_types')
        .update({'default_cost_per_kg': defaultCostFrom(roll.cost).value})
        .eq('id', type);
    expect(
      (await repository.find(id)).material.defaultCostPerKg,
      Decimal('133.333333'),
    );
    await repository.remove(id);
  });

  test('CA-M003-03: conflito e excluído; arquivar e reativar', () async {
    final id = await repository.create(input());
    final target = (await repository.find(id)).info.target;
    await repository.archive(target);
    expect((await repository.find(id)).isArchived, isTrue);

    await expectLater(repository.reactivate(target), throwsCode('conflict'));
    await repository.reactivate((id: id, version: 2));
    expect((await repository.find(id)).isArchived, isFalse);

    await repository.remove(id);
    await expectLater(repository.archive(target), throwsCode('notFound'));
    await expectLater(repository.find(id), throwsCode('notFound'));
    await expectLater(repository.remove(id), throwsCode('notFound'));
  });

  test('CA-M005-04: tipo que não existe mais', () async {
    await expectLater(
      repository.create(
        input(material: '00000000-0000-4000-8000-00000000000f'),
      ),
      throwsCode('missingReference'),
    );
  });

  test('CA-M005-05: rolo em uso não é excluído', () async {
    final id = await repository.create(input());
    final simulation = await createSimulation(
      client,
      materialType: type,
      roll: id,
    );
    await expectLater(repository.remove(id), throwsCode('inUse'));
    await client.from('simulations').delete().eq('id', simulation);
    await repository.remove(id);
  });

  test('RF-M005-02: filtros, busca e cada ordem, sem data no fim', () async {
    await repository.create(
      input(brand: 'a', price: '90.00', date: '2026-03-01'),
    );
    await repository.create(input(brand: 'b', price: '120.00'));
    final c = await repository.create(
      input(
        brand: 'c',
        price: '50.00',
        date: '2025-01-01',
        material: otherType,
      ),
    );
    await repository.archive((id: c, version: 1));

    expect(await brands(), ['b', 'a']);
    expect(
      await brands(filters: const RollFilters(status: RollStatus.archived)),
      ['c'],
    );
    const all = RollStatus.all;
    expect(
      await brands(
        filters: RollFilters(status: all, type: (id: otherType, name: 'B')),
      ),
      ['c'],
    );
    for (final (sort, expected) in [
      (RollSort.newest, ['c', 'b', 'a']),
      (RollSort.costAsc, ['c', 'a', 'b']),
      (RollSort.costDesc, ['b', 'a', 'c']),
      (RollSort.purchaseNewest, ['a', 'c', 'b']),
      (RollSort.purchaseOldest, ['c', 'a', 'b']),
    ]) {
      expect(
        await brands(
          filters: RollFilters(status: all, sort: sort),
        ),
        expected,
        reason: sort.name,
      );
    }
    expect(await brands(search: '${tag.toUpperCase()} A'), ['a']);
    expect(await brands(search: '${tag}_%'), isEmpty);
  });
}
