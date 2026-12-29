// Cadastros lidos para a simulação, no Supabase local. flutter test --tags contract
@Tags(['contract'])
library;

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
import 'package:controla_fluxo_3d/features/printers/data/printer_datasource.dart';
import 'package:controla_fluxo_3d/features/printers/data/printer_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  final changes = RecordChanges();
  final signals = SessionSignals();
  final tag = 'ct${Random().nextInt(1 << 32)}';
  late String type;

  setUpAll(() async {
    client = await contractClient();
    final row = await client
        .from('material_types')
        .insert({'name': '$tag tipo', 'default_cost_per_kg': '110.123456'})
        .select('id')
        .single();
    type = row['id'] as String;
  });

  tearDownAll(() async {
    await client.from('printers').delete().like('name', '$tag%');
    await client.from('filament_rolls').delete().eq('material_type_id', type);
    await client.from('material_types').delete().eq('id', type);
    await client.from('sales_channels').delete().like('name', '$tag%');
    await client.dispose();
  });

  Map<String, Object?> rollRow(String brand, {bool archived = false}) => {
    'material_type_id': type,
    'brand': brand,
    'net_weight_g': '750.00',
    'purchase_price': '999999.99',
    'shipping_cost': '0.01',
    'is_archived': archived,
  };

  test('RF-M008-03: tipos trazem o custo padrão exato', () async {
    final types = await MaterialTypeRepositoryImpl(
      MaterialTypeDatasource(client),
      changes,
      signals,
    ).listWithCosts();
    final mine = types.singleWhere((item) => item.id == type);
    expect(mine.defaultCostPerKg, Decimal('110.123456'));
  });

  test('RF-M008-03: a leitura em blocos não perde nem repete rolos, e '
      'arquivados não vêm', () async {
    // Mais que o limite de linhas do PostgREST.
    await client.from('filament_rolls').insert([
      for (var i = 0; i < 1100; i++) rollRow('lote $i'),
      rollRow('arquivado', archived: true),
    ]);
    final rolls = await RollRepositoryImpl(
      RollDatasource(client),
      changes,
      signals,
    ).listActive();
    final mine = rolls.where((r) => r.materialTypeId == type).toList();

    expect(mine, hasLength(1100));
    expect({for (final r in mine) r.id}, hasLength(1100));
    expect(mine.map((r) => r.brand), isNot(contains('arquivado')));
    expect(mine.first.materialName, '$tag tipo');
    expect(mine.first.cost.netWeight, Decimal('750.00'));
    expect(mine.first.cost.purchasePrice, Decimal('999999.99'));
    expect(mine.first.cost.shippingCost, Decimal('0.01'));
    await client.from('filament_rolls').delete().eq('material_type_id', type);
  });

  test('RF-M008-03: os rolos mais recentes vêm primeiro', () async {
    await client.from('filament_rolls').insert(rollRow('antigo'));
    await client.from('filament_rolls').insert(rollRow('novo'));
    final rolls = await RollRepositoryImpl(
      RollDatasource(client),
      changes,
      signals,
    ).listActive();
    expect(
      [
        for (final r in rolls)
          if (r.materialTypeId == type) r.brand,
      ],
      ['novo', 'antigo'],
    );
  });

  test('RF-M008-02: impressoras ativas com o que o cálculo usa', () async {
    Future<void> printer(String name, {bool archived = false}) =>
        client.rpc<String>(
          'create_printer',
          params: {
            'p_name': '$tag $name',
            'p_manufacturer': null,
            'p_model': null,
            'p_purchase_price': '2400.00',
            'p_lifespan_hours': 6000,
            'p_default_power_w': '80.00',
            'p_max_power_w': null,
            'p_standby_power_w': null,
            'p_maintenance_cost_per_hour': '0.300000',
            'p_notes': null,
            'p_material_powers': [
              {'material_type_id': type, 'power_w': '75.00'},
            ],
          },
        );
    await printer('ativa');
    await printer('fora');
    await client
        .from('printers')
        .update({'is_archived': true})
        .eq('name', '$tag fora');

    final all = await PrinterRepositoryImpl(
      PrinterDatasource(client),
      changes,
      signals,
    ).listActive();
    final mine = all.where((p) => p.name.startsWith(tag)).single;
    expect(mine.name, '$tag ativa');
    expect(mine.purchasePrice, Decimal('2400.00'));
    expect(mine.lifespanHours, 6000);
    expect(mine.defaultPower, Decimal('80.00'));
    expect(mine.maintenanceCostPerHour!.value, startsWith('0.3'));
    expect(mine.materialPowers.single.power, Decimal('75.00'));
  });

  test('RF-M008-11: canais ativos, com os percentuais exatos', () async {
    await client.from('sales_channels').insert([
      {
        'name': '$tag b',
        'commission_percent': '14.00',
        'tax_percent': '6.00',
        'fixed_fee': '4.00',
        'fixed_fee_basis': 'per_order',
        'target_margin_percent': '30.00',
        'packaging_cost': '1.50',
      },
    ]);
    await client.from('sales_channels').insert([
      {'name': '$tag a'},
    ]);
    await client.from('sales_channels').insert([
      {'name': '$tag z', 'is_archived': true},
    ]);
    final all = await ChannelRepositoryImpl(
      ChannelDatasource(client),
      changes,
      signals,
    ).listActive();
    final mine = all.where((c) => c.name.startsWith(tag)).toList();
    expect([for (final c in mine) c.name], ['$tag a', '$tag b']);
    expect(mine.last.commission, Decimal('14.00'));
    expect(mine.first.isConfigured, isFalse);
  });
}
