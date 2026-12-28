// Impressoras contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/printers/data/printer_datasource.dart';
import 'package:controla_fluxo_3d/features/printers/data/printer_repository_impl.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

void main() {
  late SupabaseClient client;
  late PrinterRepository repository;
  final changes = RecordChanges();
  final published = <RecordChange>[];
  final tag = 'ct${Random().nextInt(1 << 32)}';
  final created = <String>[];
  late String pla;
  late String petg;
  ({String id, int version})? previousDefault;

  Future<({String id, int version})?> currentDefault() async {
    final row = await client
        .from('printers')
        .select('id, version')
        .eq('is_default', true)
        .maybeSingle();
    return row == null
        ? null
        : (id: row['id'] as String, version: row['version'] as int);
  }

  setUpAll(() async {
    client = await contractClient();
    previousDefault = await currentDefault();
    changes.of('printer').listen(published.add);
    repository = PrinterRepositoryImpl(
      PrinterDatasource(client),
      changes,
      SessionSignals(),
    );
    final types = await client.from('material_types').select('id, name');
    String type(String name) =>
        types.firstWhere((t) => t['name'] == name)['id'] as String;
    pla = type('PLA');
    petg = type('PETG');
  });

  tearDownAll(() async {
    for (final id in created) {
      await client.from('printers').delete().eq('id', id);
    }
    // Restaura a padrão que havia.
    final previous = previousDefault;
    if (previous != null) {
      final row = await client
          .from('printers')
          .select('version')
          .eq('id', previous.id)
          .single();
      await client.rpc<void>(
        'set_default_printer',
        params: {'p_id': previous.id, 'p_version': row['version']},
      );
    }
    await client.dispose();
  });

  PrinterInput input(
    String name, {
    String? model,
    String? price = '2400.00',
    int? hours = 6000,
    String? power = '80.00',
    String? max,
    String? notes,
    Map<String, String> powers = const {},
  }) => (
    name: '$tag $name',
    manufacturer: null,
    model: model,
    purchasePrice: price == null ? null : Decimal(price),
    lifespanHours: hours,
    defaultPower: power == null ? null : Decimal(power),
    maxPower: max == null ? null : Decimal(max),
    standbyPower: null,
    maintenanceCostPerHour: null,
    notes: notes,
    materialPowers: [
      for (final MapEntry(key: type, value: watts) in powers.entries)
        (materialTypeId: type, power: Decimal(watts)),
    ],
  );

  Future<String> create(PrinterInput value) async {
    final id = await repository.create(value);
    created.add(id);
    return id;
  }

  Future<List<String>> names({
    PrinterFilters filters = const PrinterFilters(),
    String? search,
  }) async {
    final page = await repository.list((
      page: 1,
      size: 50,
      search: search ?? tag,
      filters: filters,
    ));
    return [for (final p in page.items) p.name.substring(tag.length + 1)];
  }

  test('CA-M004-01: cria, edita com potências e apaga um campo', () async {
    final id = await create(
      input(
        'um',
        model: 'A1',
        max: '150.00',
        notes: 'nota',
        powers: {pla: '80.00', petg: '75.00'},
      ),
    );
    var printer = await repository.find(id);
    expect(printer.purchasePrice, Decimal('2400.00'));
    expect(printer.lifespanHours, 6000);
    expect(printer.maxPower, Decimal('150.00'));
    expect(printer.info.createdBy, 'Contract Test');
    expect(
      {for (final p in printer.materialPowers) p.materialName: p.power.value},
      {'PLA': '80.00', 'PETG': '75.00'},
    );

    await repository.update(
      printer.info.target,
      input('um', powers: {pla: '90.00'}),
    );
    printer = await repository.find(id);
    expect(
      (printer.model, printer.notes, printer.maxPower),
      (null, null, null),
    );
    expect(printer.materialPowers.single.power, Decimal('90.00'));
    await pumpEventQueue();
    expect(published.where((c) => c.id == id), hasLength(2));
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
    await expectLater(repository.archive(target), throwsCode('notFound'));
    await expectLater(repository.remove(id), throwsCode('notFound'));
  });

  test(
    'CA-M004-06: só uma padrão, e arquivar a padrão deixa nenhuma',
    () async {
      final a = await create(input('p1'));
      final b = await create(input('p2'));
      await repository.setDefault((id: a, version: 1));
      await repository.setDefault((id: b, version: 1));
      final defaults = await client
          .from('printers')
          .select('id')
          .eq('is_default', true);
      expect(defaults.map((r) => r['id']), [b]);
      expect((await repository.findDefault())?.id, b);

      final current = await repository.find(b);
      await repository.archive(current.info.target);
      expect(await currentDefault(), isNull);
      expect(await repository.findDefault(), isNull);
      final archived = await repository.find(b);
      expect((archived.isArchived, archived.isDefault), (true, false));
      await pumpEventQueue();
      // A troca de padrão avisa sem id: quem mostra qualquer impressora relê.
      expect(published.where((c) => c.id.isEmpty), hasLength(2));
    },
  );

  test('RN-004-06: nome repetido ao gravar e ao reativar', () async {
    final a = await create(input('rep'));
    await expectLater(create(input('REP')), throwsCode('duplicate'));
    await repository.archive((id: a, version: 1));
    await create(input('rep'));
    await expectLater(
      repository.reactivate((id: a, version: 2)),
      throwsCode('duplicate'),
    );
  });

  test('CA-M004-07: só mudar potência remove o aviso de estimativa', () async {
    final id = await create(input('est'));
    await client
        .from('printers')
        .update({'has_estimated_power': true})
        .eq('id', id);
    var printer = await repository.find(id);
    await repository.update(printer.info.target, input('est renomeada'));
    printer = await repository.find(id);
    expect(printer.hasEstimatedPower, isTrue);
    await repository.update(
      printer.info.target,
      input('est renomeada', power: '81.00'),
    );
    expect((await repository.find(id)).hasEstimatedPower, isFalse);
  });

  test('CA-M004-08: tipo que não existe mais', () async {
    await expectLater(
      create(
        input(
          'sem tipo',
          powers: {'00000000-0000-4000-8000-00000000000f': '80.00'},
        ),
      ),
      throwsCode('missingReference'),
    );
  });

  test('CA-M004-03: impressora em uso não é excluída', () async {
    final id = await create(input('uso'));
    final simulation = await createSimulation(
      client,
      materialType: pla,
      printer: id,
    );
    await expectLater(repository.remove(id), throwsCode('inUse'));
    await client.from('simulations').delete().eq('id', simulation);
    await repository.remove(id);
  });

  test(
    'RF-M004-01: busca, filtros, ordens e contagem de incompletas',
    () async {
      final before = await repository.countIncomplete();
      await create(input('f-b', power: '100.00', model: 'Mk'));
      await create(input('f-a', price: null, power: null));
      final c = await create(input('f-c', hours: null, power: '50.00'));
      expect(await repository.countIncomplete(), before + 2);
      await repository.archive((id: c, version: 1));
      expect(await repository.countIncomplete(), before + 1);

      final search = '$tag f-';
      expect(await names(search: search), ['f-a', 'f-b']);
      expect(await names(search: 'Mk'), contains('f-b'));
      const all = PrinterStatus.all;
      expect(
        await names(
          search: search,
          filters: const PrinterFilters(
            registration: PrinterRegistration.incomplete,
            status: all,
          ),
        ),
        ['f-a', 'f-c'],
      );
      expect(
        await names(
          search: search,
          filters: const PrinterFilters(
            registration: PrinterRegistration.complete,
          ),
        ),
        ['f-b'],
      );
      expect(
        await names(
          search: search,
          filters: const PrinterFilters(status: PrinterStatus.archived),
        ),
        ['f-c'],
      );
      for (final (sort, expected) in [
        (PrinterSort.nameDesc, ['f-c', 'f-b', 'f-a']),
        (PrinterSort.powerAsc, ['f-c', 'f-b', 'f-a']),
        (PrinterSort.powerDesc, ['f-b', 'f-c', 'f-a']),
      ]) {
        expect(
          await names(
            search: search,
            filters: PrinterFilters(status: all, sort: sort),
          ),
          expected,
          reason: sort.name,
        );
      }
    },
  );
}
