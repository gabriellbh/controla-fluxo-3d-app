// Simulações contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_datasource.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/material_type_repository_impl.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_datasource.dart';
import 'package:controla_fluxo_3d/features/materials/data/roll_repository_impl.dart';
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
    await repository.approve(target);
    final approved = await repository.find(id);
    expect(approved.snapshot.details.status, SimulationStatus.approved);
    expect(approved.info.version, 2);
    await expectLater(repository.approve(target), throwsCode('conflict'));
    await client.from('simulations').delete().eq('id', id);
    await expectLater(repository.approve(target), throwsCode('notFound'));
    await expectLater(repository.find(id), throwsCode('notFound'));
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
