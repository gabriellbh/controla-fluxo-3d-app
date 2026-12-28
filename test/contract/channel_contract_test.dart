// Canais de venda contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_datasource.dart';
import 'package:controla_fluxo_3d/features/channels/data/channel_repository_impl.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late ChannelRepository repository;
  final changes = RecordChanges();
  final published = <RecordChange>[];
  final tag = 'ct${Random().nextInt(1 << 32)}';
  final created = <String>[];
  String? previousDefault;

  setUpAll(() async {
    client = await contractClient();
    changes.of('channel').listen(published.add);
    repository = ChannelRepositoryImpl(
      ChannelDatasource(client),
      changes,
      SessionSignals(),
    );
    previousDefault = (await repository.findDefault())?.id;
  });

  tearDownAll(() async {
    for (final id in created) {
      await client.from('sales_channels').delete().eq('id', id);
    }
    // Restaura o padrão que havia.
    final previous = previousDefault;
    if (previous != null) {
      final row = await repository.find(previous);
      await repository.setDefault(row.info.target);
    }
    await client.dispose();
  });

  ChannelInput input(
    String name, {
    String commission = '14.00',
    String tax = '6.00',
    String fee = '4.00',
    FixedFeeBasis? basis = FixedFeeBasis.perUnit,
    String margin = '30.00',
    String packaging = '1.50',
    String? notes,
  }) => (
    name: '$tag $name',
    commission: Decimal(commission),
    tax: Decimal(tax),
    fixedFee: Decimal(fee),
    fixedFeeBasis: basis,
    targetMargin: Decimal(margin),
    packagingCost: Decimal(packaging),
    notes: notes,
  );

  Future<String> create(ChannelInput value) async {
    final id = await repository.create(value);
    created.add(id);
    return id;
  }

  Future<List<String>> names({
    ChannelStatus status = ChannelStatus.active,
    String? search,
  }) async {
    final page = await repository.list((
      page: 1,
      size: 50,
      search: search ?? tag,
      filters: ChannelFilters(status: status),
    ));
    return [for (final c in page.items) c.name.substring(tag.length + 1)];
  }

  test('RF-M006-07: cria, lê e edita todos os campos', () async {
    final id = await create(input('um', notes: 'nota'));
    var channel = await repository.find(id);
    expect(channel.commission, Decimal('14.00'));
    expect(channel.fixedFee, Decimal('4.00'));
    expect(channel.fixedFeeBasis, FixedFeeBasis.perUnit);
    expect(channel.packagingCost, Decimal('1.50'));
    expect((channel.notes, channel.isConfigured), ('nota', true));
    expect(channel.info.createdBy, 'Contract Test');

    await repository.update(
      channel.info.target,
      input('um', basis: FixedFeeBasis.perOrder),
    );
    channel = await repository.find(id);
    expect(channel.fixedFeeBasis, FixedFeeBasis.perOrder);
    expect(channel.notes, isNull);
    await pumpEventQueue();
    expect(published.where((c) => c.id == id), hasLength(2));
  });

  test('CA-M006-04: taxas zero configuram o canal', () async {
    // Como os canais iniciais: só o nome.
    final row = await client
        .from('sales_channels')
        .insert({'name': '$tag vazio'})
        .select('id')
        .single();
    final id = row['id'] as String;
    created.add(id);
    var channel = await repository.find(id);
    expect((channel.isConfigured, channel.commission), (false, null));

    await repository.update(
      channel.info.target,
      input(
        'vazio',
        commission: '0',
        tax: '0',
        fee: '0',
        basis: null,
        margin: '0',
        packaging: '0',
      ),
    );
    channel = await repository.find(id);
    expect(channel.isConfigured, isTrue);
    expect(channel.fixedFeeBasis, isNull);
  });

  test('CA-M006-10: taxa maior que zero sem forma é recusada', () async {
    await expectLater(
      create(input('forma', basis: null)),
      throwsCode('unknown'),
    );
  });

  test('CA-M006-02: soma de 100% é recusada, e 99,99% é aceita', () async {
    await expectLater(
      create(input('soma', commission: '50', tax: '20', margin: '30')),
      throwsCode('unknown'),
    );
    await create(input('soma', commission: '50', tax: '20', margin: '29.99'));
  });

  test('CA-M003-03: conflito e inexistente', () async {
    final id = await create(input('dois'));
    final target = (await repository.find(id)).info.target;
    await repository.update(target, input('dois'));
    await expectLater(
      repository.update(target, input('dois')),
      throwsCode('conflict'),
    );
    await expectLater(repository.archive(target), throwsCode('conflict'));
    await expectLater(repository.setDefault(target), throwsCode('conflict'));
    await repository.remove(id);
    await expectLater(repository.find(id), throwsCode('notFound'));
    await expectLater(
      repository.update(target, input('dois')),
      throwsCode('notFound'),
    );
    await expectLater(repository.setDefault(target), throwsCode('notFound'));
    await expectLater(repository.remove(id), throwsCode('notFound'));
  });

  test('CA-M006-09: só um padrão, e arquivar o padrão deixa nenhum', () async {
    final a = await create(input('p1'));
    final b = await create(input('p2'));
    await repository.setDefault((id: a, version: 1));
    await repository.setDefault((id: b, version: 1));
    final defaults = await client
        .from('sales_channels')
        .select('id')
        .eq('is_default', true);
    expect(defaults.map((r) => r['id']), [b]);
    expect((await repository.findDefault())?.id, b);

    await repository.archive((await repository.find(b)).info.target);
    expect(await repository.findDefault(), isNull);
    final archived = await repository.find(b);
    expect((archived.isArchived, archived.isDefault), (true, false));
    await pumpEventQueue();
    // A troca de padrão avisa sem id: quem mostra qualquer canal relê.
    expect(published.where((c) => c.id.isEmpty), hasLength(2));
  });

  test('RN-006-06: nome repetido ao gravar e ao reativar', () async {
    final a = await create(input('rep'));
    await expectLater(create(input('REP')), throwsCode('duplicate'));
    await repository.archive((id: a, version: 1));
    await create(input('rep'));
    await expectLater(
      repository.reactivate((id: a, version: 2)),
      throwsCode('duplicate'),
    );
  });

  test('RF-M006-05: busca, filtros, ordem e contagens', () async {
    final before = await repository.counts();
    await create(input('f-b'));
    final c = await create(input('f-c'));
    final row = await client
        .from('sales_channels')
        .insert({'name': '$tag f-a'})
        .select('id')
        .single();
    created.add(row['id'] as String);
    var counts = await repository.counts();
    expect(counts.active, before.active + 3);
    expect(counts.notConfigured, before.notConfigured + 1);
    await repository.archive((id: c, version: 1));
    counts = await repository.counts();
    expect(counts.active, before.active + 2);

    final search = '$tag f-';
    expect(await names(search: search), ['f-a', 'f-b']);
    expect(await names(search: search, status: ChannelStatus.archived), [
      'f-c',
    ]);
    expect(await names(search: search, status: ChannelStatus.all), [
      'f-a',
      'f-b',
      'f-c',
    ]);
    expect(await names(search: '$tag %'), isEmpty);
  });

  test('RN-006-07: canal em uso não é excluído', () async {
    final id = await create(input('uso'));
    final types = await client.from('material_types').select('id').limit(1);
    final simulation = await createSimulation(
      client,
      materialType: types.first['id'] as String,
      channel: id,
    );
    await expectLater(repository.remove(id), throwsCode('inUse'));
    await client.from('simulations').delete().eq('id', simulation);
    await repository.remove(id);
  });
}
