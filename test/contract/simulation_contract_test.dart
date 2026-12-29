// Simulações contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/sao_paulo.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_datasource.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_repository_impl.dart';
import 'package:controla_fluxo_3d/features/printers/data/printer_datasource.dart';
import 'package:controla_fluxo_3d/features/printers/data/printer_repository_impl.dart';
import 'package:controla_fluxo_3d/features/simulations/data/costing_dto.dart';
import 'package:controla_fluxo_3d/features/simulations/data/simulation_datasource.dart';
import 'package:controla_fluxo_3d/features/simulations/data/simulation_repository_impl.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation_repository.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/simulations/simulation_fixtures.dart';
import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late SimulationRepository repository;
  final changes = RecordChanges();
  final signals = SessionSignals();
  final published = <RecordChange>[];
  final tag = 'ct${Random().nextInt(1 << 32)}';
  final created = <String>[];
  late String type, rollId, printerId, channelId;

  setUpAll(() async {
    client = await contractClient();
    changes.of('simulation').listen(published.add);
    repository = SimulationRepositoryImpl(
      SimulationDatasource(client),
      changes,
      signals,
    );
    Future<String> insert(String table, Map<String, Object?> values) async =>
        (await client.from(table).insert(values).select('id').single())['id']
            as String;
    type = await insert('material_types', {
      'name': '$tag tipo',
      'default_cost_per_kg': '110.000000',
    });
    rollId = await insert('filament_rolls', {
      'material_type_id': type,
      'brand': 'Voolt',
      'color': 'Preto',
      'net_weight_g': '750.00',
      'purchase_price': '90.00',
      'shipping_cost': '10.00',
    });
    channelId = await insert('sales_channels', {
      'name': '$tag canal',
      'commission_percent': '14.00',
      'tax_percent': '6.00',
      'fixed_fee': '4.00',
      'fixed_fee_basis': 'per_unit',
      'target_margin_percent': '30.00',
      'packaging_cost': '1.50',
    });
    printerId = await client.rpc<String>(
      'create_printer',
      params: {
        'p_name': '$tag impressora',
        'p_manufacturer': null,
        'p_model': null,
        'p_purchase_price': '2400.00',
        'p_lifespan_hours': 6000,
        'p_default_power_w': '80.00',
        'p_max_power_w': null,
        'p_standby_power_w': null,
        'p_maintenance_cost_per_hour': null,
        'p_notes': null,
        'p_material_powers': <Object>[],
      },
    );
  });

  tearDownAll(() async {
    await client.from('simulations').delete().like('name', '$tag%');
    for (final (table, id) in [
      ('printers', printerId),
      ('sales_channels', channelId),
      ('filament_rolls', rollId),
      ('material_types', type),
    ]) {
      await client.from(table).delete().eq('id', id);
    }
    await client.dispose();
  });

  SimulationSources reference() => sources(
    printers: [printer(id: printerId)],
    materialTypes: [typeSummary(type)],
    rolls: [roll(id: rollId, materialTypeId: type)],
    channels: [channel(id: channelId)],
  );

  SimulationSnapshot snapshot({
    String? name,
    String material = '',
    String? roll,
    SimulationStatus status = SimulationStatus.underReview,
  }) {
    final current = draft(
      printerId: printerId,
      channelId: channelId,
      materials: [
        row(materialTypeId: material.isEmpty ? type : material, rollId: roll),
      ],
    );
    final from = material.isEmpty
        ? reference()
        : sources(
            printers: [printer(id: printerId)],
            materialTypes: [typeSummary(material)],
            channels: [channel(id: channelId)],
          );
    return toSnapshot(
      (
        name: name ?? '$tag simulação',
        description: null,
        notes: null,
        extraCostsDescription: null,
        status: status,
      ),
      current,
      simulate(current, from),
    )!;
  }

  Future<String> create(SimulationSnapshot value) async {
    final id = await repository.create(value);
    created.add(id);
    return id;
  }

  /// Todas as colunas, menos as que o banco cria.
  Future<Map<String, dynamic>> columns(String id) async {
    final row = await client
        .from('simulations')
        .select(
          'name, description, notes, status, extra_costs_description, '
          '$costingSelect, '
          'materials:simulation_materials($materialColumns)',
        )
        .eq('id', id)
        .single();
    return row;
  }

  test(
    'CA-M008-02: grava as mesmas colunas da simulação feita no web',
    () async {
      final web =
          (jsonDecode(
                File('test/fixtures/web_simulation.json').readAsStringSync(),
              ) as Map)['reference']
              as Map;
      final params = {
        ...(web['p_simulation'] as Map).cast<String, Object?>(),
        'name': '$tag simulação',
        'description': null,
        'extra_costs_description': null,
        'status': 'under_review',
        'printer_id': printerId,
        'printer_name': 'A1 Mini',
        'sales_channel_id': channelId,
      };
      final webId = await client.rpc<String>(
        'create_simulation',
        params: {
          'p_simulation': params,
          'p_materials': [
            {
              ...((web['p_materials'] as List).single as Map)
                  .cast<String, Object?>(),
              'material_type_id': type,
            },
          ],
        },
      );
      final appId = await create(snapshot());

      expect(await columns(appId), await columns(webId));
      await pumpEventQueue();
      expect(published.where((c) => c.id == appId), hasLength(1));
    },
  );

  test(
    'RF-M008-17: o detalhe volta com os valores, a autoria e o rolo',
    () async {
      final id = await create(snapshot(roll: rollId));
      final saved = await repository.find(id);
      final costing = saved.snapshot.costing;

      expect(saved.info.createdBy, 'Contract Test');
      expect(saved.info.version, 1);
      expect(costing.printerId, printerId);
      expect(costing.materials.single.rollLabel, 'PLA · Voolt · Preto');
      // O banco corta nas casas da coluna.
      expect(
        costing.materials.single.costPerKg.value,
        startsWith('133.333333'),
      );
      expect(costing.quote.suggested.price.value, isNotEmpty);
    },
  );

  test(
    'RF-M008-16: a lista vem das mais recentes para as mais antigas',
    () async {
      final first = await create(snapshot(name: '$tag primeira'));
      final second = await create(snapshot(name: '$tag segunda'));
      final page = await repository.list((
        page: 1,
        size: 2,
        search: '',
        filters: const SimulationFilters(),
      ));
      expect([for (final item in page.items) item.id], [second, first]);
      expect(page.total, greaterThanOrEqualTo(2));
      expect(page.items.first.pieces, 4);
      expect(page.items.first.unitCost, isA<Decimal>());
    },
  );

  test('RN-M008-07: a última simulação dá o primeiro material', () async {
    await create(snapshot(roll: rollId));
    expect(await repository.lastMaterial(), (
      materialTypeId: type,
      rollId: rollId,
    ));
  });

  test('CA-M008-02: item que não existe mais é missingReference', () async {
    await expectLater(
      repository.create(
        snapshot(material: '00000000-0000-4000-8000-00000000000f'),
      ),
      throwsCode('missingReference'),
    );
  });

  test('RF-M008-13: aprovar, conflito e excluída', () async {
    final id = await create(snapshot());
    final target = (await repository.find(id)).info.target;
    await repository.setStatus(target, SimulationStatus.approved);
    final approved = await repository.find(id);
    expect(approved.snapshot.details.status, SimulationStatus.approved);
    expect(approved.info.version, 2);
    await expectLater(
      repository.setStatus(target, SimulationStatus.approved),
      throwsCode('conflict'),
    );
    await client.from('simulations').delete().eq('id', id);
    await expectLater(
      repository.setStatus(target, SimulationStatus.approved),
      throwsCode('notFound'),
    );
    await expectLater(repository.find(id), throwsCode('notFound'));
  });

  Future<List<String>> ids(
    SimulationFilters filters, {
    String search = '',
    int size = 20,
  }) async {
    final page = await repository.list((
      page: 1,
      size: size,
      search: search.isEmpty ? tag : search,
      filters: filters,
    ));
    expect(page.total, greaterThanOrEqualTo(page.items.length));
    return [for (final item in page.items) item.id];
  }

  test('CA-M009-05: filtros combinados e período em São Paulo', () async {
    await client.from('simulations').delete().like('name', '$tag%');
    final first = await create(snapshot(name: '$tag 100% peça', roll: rollId));
    final second = await create(
      snapshot(name: '$tag outra', status: SimulationStatus.approved),
    );
    final printerChoice = (id: printerId, name: 'x');
    final channelChoice = (id: channelId, name: 'x');
    final typeChoice = (id: type, name: 'x');

    expect(await ids(const SimulationFilters()), [second, first]);
    expect(await ids(const SimulationFilters(), search: '100% PEÇA'), [first]);
    expect(
      await ids(const SimulationFilters(status: SimulationStatus.approved)),
      [second],
    );
    expect(
      await ids(
        SimulationFilters(
          status: SimulationStatus.approved,
          printer: printerChoice,
          channel: channelChoice,
          materialType: typeChoice,
        ),
      ),
      [second],
    );
    final filtered = await repository.list((
      page: 1,
      size: 1,
      search: tag,
      filters: SimulationFilters(materialType: typeChoice),
    ));
    expect(filtered.total, 2);
    expect(filtered.items, hasLength(1));
    expect(
      await ids(
        const SimulationFilters(
          materialType: (id: '00000000-0000-4000-8000-00000000000f', name: 'x'),
        ),
      ),
      isEmpty,
    );

    // Criadas agora: entram no dia de hoje de São Paulo.
    final today = todayInSaoPaulo();
    expect(await ids(SimulationFilters(from: today, to: today)), [
      second,
      first,
    ]);
    expect(await ids(const SimulationFilters(to: '2020-01-01')), isEmpty);
  });

  test('CA-M009-05: dois materiais do mesmo tipo contam uma vez', () async {
    await client.from('simulations').delete().like('name', '$tag%');
    final current = draft(
      printerId: printerId,
      channelId: channelId,
      materials: [
        row(materialTypeId: type),
        row(materialTypeId: type, rollId: rollId),
      ],
    );
    final id = await create(
      toSnapshot(
        (
          name: '$tag dois materiais',
          description: null,
          notes: null,
          extraCostsDescription: null,
          status: SimulationStatus.underReview,
        ),
        current,
        simulate(current, reference()),
      )!,
    );

    final page = await repository.list((
      page: 1,
      size: 20,
      search: tag,
      filters: SimulationFilters(materialType: (id: type, name: 'x')),
    ));
    expect([for (final item in page.items) item.id], [id]);
    expect(page.total, 1);
  });

  test('CA-M009-05: as ordens, com margem nula no fim', () async {
    await client.from('simulations').delete().like('name', '$tag%');
    final a = await create(snapshot(name: '$tag a'));
    final b = await create(snapshot(name: '$tag b'));
    await client
        .from('simulations')
        .update({'net_margin_percent': null})
        .eq('id', b);

    Future<List<String>> by(SimulationSort sort) =>
        ids(SimulationFilters(sort: sort));
    expect(await by(SimulationSort.name), [a, b]);
    expect(await by(SimulationSort.marginDesc), [a, b]);
    // Empate: desempata pelo id.
    final tied = [a, b]..sort();
    expect(await by(SimulationSort.costAsc), tied);
    expect(await by(SimulationSort.priceDesc), tied);
  });

  test('RF-M009-05: atualizar, mudar situação e excluir', () async {
    final id = await create(
      snapshot(status: SimulationStatus.approved, roll: rollId),
    );
    final target = (await repository.find(id)).info.target;

    await repository.update(target, snapshot(name: '$tag editada'));
    final edited = await repository.find(id);
    expect(edited.snapshot.details.name, '$tag editada');
    expect(edited.snapshot.details.status, SimulationStatus.approved);
    expect(edited.snapshot.costing.materials.single.rollId, isNull);
    expect(edited.info.version, 2);
    await expectLater(
      repository.update(target, snapshot()),
      throwsCode('conflict'),
    );

    await repository.setStatus(
      edited.info.target,
      SimulationStatus.underReview,
    );
    expect(
      (await repository.find(id)).snapshot.details.status,
      SimulationStatus.underReview,
    );

    expect(
      [
        for (final item in await repository.findMany([id])) item.info.id,
      ],
      [id],
    );
    await repository.remove(id);
    await expectLater(repository.remove(id), throwsCode('notFound'));
    await expectLater(
      repository.update(edited.info.target, snapshot()),
      throwsCode('notFound'),
    );
    expect(await repository.findMany([id]), isEmpty);
  });

  test('RN-009-24: as opções dos filtros trazem os arquivados', () async {
    final channels = ChannelRepositoryImpl(
      ChannelDatasource(client),
      changes,
      signals,
    );
    await client
        .from('sales_channels')
        .update({'is_archived': true})
        .eq('id', channelId);
    addTearDown(
      () => client
          .from('sales_channels')
          .update({'is_archived': false})
          .eq('id', channelId),
    );

    final option = (await channels.listOptions()).firstWhere(
      (item) => item.id == channelId,
    );
    expect(option.isArchived, isTrue);
    final printers = await PrinterRepositoryImpl(
      PrinterDatasource(client),
      changes,
      signals,
    ).listOptions();
    expect(printers.map((item) => item.id), contains(printerId));
  });

  test('RN-006-07: cadastro usado numa simulação não é excluído', () async {
    await create(snapshot(roll: rollId));
    await expectLater(
      RollRepositoryImpl(
        RollDatasource(client),
        changes,
        signals,
      ).remove(rollId),
      throwsCode('inUse'),
    );
    await expectLater(
      MaterialTypeRepositoryImpl(
        MaterialTypeDatasource(client),
        changes,
        signals,
      ).remove(type),
      throwsCode('inUse'),
    );
    await expectLater(
      ChannelRepositoryImpl(
        ChannelDatasource(client),
        changes,
        signals,
      ).remove(channelId),
      throwsCode('inUse'),
    );
  });
}
