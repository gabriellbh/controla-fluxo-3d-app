// Produtos contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';

import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/products/data/category_repository_impl.dart';
import 'package:controla_fluxo_3d/features/products/data/product_datasource.dart';
import 'package:controla_fluxo_3d/features/products/data/product_repository_impl.dart';
import 'package:controla_fluxo_3d/features/products/domain/category_repository.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_repository.dart';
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
  late ProductRepository repository;
  late CategoryRepository categories;
  late SimulationRepository simulations;
  final changes = RecordChanges();
  final signals = SessionSignals();
  final published = <RecordChange>[];
  final tag = 'cp${Random().nextInt(1 << 32)}';
  late String type, printerId, channelId;

  Future<String> insert(String table, Map<String, Object?> values) async =>
      (await client.from(table).insert(values).select('id').single())['id']
          as String;

  setUpAll(() async {
    client = await contractClient();
    changes.of('product').listen(published.add);
    repository = ProductRepositoryImpl(
      ProductDatasource(client),
      changes,
      signals,
    );
    categories = CategoryRepositoryImpl(client, changes, signals);
    simulations = SimulationRepositoryImpl(
      SimulationDatasource(client),
      changes,
      signals,
    );
    type = await insert('material_types', {
      'name': '$tag tipo',
      'default_cost_per_kg': '110.000000',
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
    await client.from('products').delete().like('name', '$tag%');
    await client.from('product_categories').delete().like('name', '$tag%');
    await client.from('simulations').delete().like('name', '$tag%');
    for (final (table, id) in [
      ('printers', printerId),
      ('sales_channels', channelId),
      ('material_types', type),
    ]) {
      await client.from(table).delete().eq('id', id);
    }
    await client.dispose();
  });

  SimulationDraft current() => draft(
    printerId: printerId,
    channelId: channelId,
    pieces: 3,
    materials: [row(materialTypeId: type)],
  );

  CostingSnapshot costing() => toCosting(
    current(),
    simulate(
      current(),
      sources(
        printers: [printer(id: printerId)],
        materialTypes: [typeSummary(type)],
        channels: [channel(id: channelId)],
      ),
    ),
  )!;

  ProductFees fees() => (
    channelId: channelId,
    channelName: '$tag canal',
    commission: d('14.00'),
    tax: d('6.00'),
    fixedFee: d('4.00'),
    fixedFeeBasis: .perUnit,
    unitsPerOrder: null,
  );

  ProductDetails details(
    String name, {
    String? sku,
    String? categoryId,
    String price = '30.00',
    bool isActive = true,
  }) => (
    name: '$tag $name',
    sku: sku,
    description: null,
    notes: null,
    categoryId: categoryId,
    isActive: isActive,
    photoId: null,
    salePrice: d(price),
  );

  ProductInput manual(
    String name, {
    String? sku,
    String? categoryId,
    String cost = '5.000000',
    String price = '30.00',
    TechnicalData? technical,
  }) => (
    details: details(name, sku: sku, categoryId: categoryId, price: price),
    simulationId: null,
    costOrigin: CostOrigin.manual,
    unitCost: d(cost),
    suggestedPrice: null,
    fees: fees(),
    technical: technical,
    costing: null,
  );

  Future<String> createSimulationNamed(String name) async {
    final draftNow = current();
    final calculation = simulate(
      draftNow,
      sources(
        printers: [printer(id: printerId)],
        materialTypes: [typeSummary(type)],
        channels: [channel(id: channelId)],
      ),
    );
    return simulations.create(
      toSnapshot(
        (
          name: '$tag $name',
          description: 'da simulação',
          notes: null,
          extraCostsDescription: 'Ímã',
          status: SimulationStatus.underReview,
        ),
        draftNow,
        calculation,
      )!,
    );
  }

  Future<List<String>> names(
    ProductFilters filters, {
    String search = '',
  }) async {
    final page = await repository.list((
      page: 1,
      size: 20,
      search: search.isEmpty ? tag : search,
      filters: filters,
    ));
    return [for (final item in page.items) item.name.replaceFirst('$tag ', '')];
  }

  test(
    'CA-M010-01: o custo do produto é o da simulação, dígito a dígito',
    () async {
      final simulationId = await createSimulationNamed('origem');
      final source = await simulations.find(simulationId);

      final id = await repository.createFromSimulation(
        source.info.target,
        details('de simulação'),
      );
      final found = await repository.find(id);

      expect(found.costOrigin, CostOrigin.simulation);
      expect(found.unitCost, source.snapshot.costing.cost.unitCost);
      expect(found.costing!.cost.total, source.snapshot.costing.cost.total);
      expect(found.costing!.materials, source.snapshot.costing.materials);
      expect(found.technical!.extraCostsDescription, 'Ímã');
      expect(found.simulation, (id: simulationId, name: '$tag origem'));
      expect(
        found.suggestedPrice,
        source.snapshot.costing.quote.suggested.price,
      );
      // Em análise, a simulação é aprovada junto.
      final after = await simulations.find(simulationId);
      expect(after.snapshot.details.status, SimulationStatus.approved);
      expect(await repository.originatedFrom(simulationId), [
        (id: id, name: '$tag de simulação', isActive: true),
      ]);

      // Versão antiga da simulação.
      await expectLater(
        repository.createFromSimulation(source.info.target, details('tarde')),
        throwsCode('conflict'),
      );
    },
  );

  test('CA-M010-04: SKU repetido sem diferença de caixa é recusado', () async {
    await repository.create(manual('um', sku: '$tag-ABC'));
    await expectLater(
      repository.create(manual('dois', sku: '$tag-abc')),
      throwsCode('duplicate'),
    );
  });

  test('RF-M010-01: busca por nome e SKU com caracteres especiais', () async {
    await repository.create(manual('a, (b) "c"', sku: '$tag%x_y'));
    await repository.create(manual('outro'));

    for (final term in [', (b)', '"c"', '$tag%x_', '(b) "']) {
      expect(await names(const ProductFilters(), search: term), [
        'a, (b) "c"',
      ], reason: term);
    }
  });

  test('RF-M010-01: filtros por situação e categoria, e ordens', () async {
    await client.from('products').delete().like('name', '$tag%');
    final category = await categories.create('$tag decoração');
    await repository.create(
      manual('B', categoryId: category, cost: '2', price: '10.00'),
    );
    final a = await repository.create(manual('A', cost: '9', price: '50.00'));

    expect(await names(const ProductFilters()), ['A', 'B']);
    expect(await names(const ProductFilters(sort: ProductSort.name)), [
      'A',
      'B',
    ]);
    expect(await names(const ProductFilters(sort: ProductSort.costAsc)), [
      'B',
      'A',
    ]);
    expect(await names(const ProductFilters(sort: ProductSort.priceDesc)), [
      'A',
      'B',
    ]);
    expect(await names(ProductFilters(category: (id: category, name: 'x'))), [
      'B',
    ]);
    expect(
      await names(const ProductFilters(category: (id: null, name: 'sem'))),
      ['A'],
    );

    final found = await repository.find(a);
    await repository.setActive(found.info.target, isActive: false);
    expect(await names(const ProductFilters(status: ProductStatus.inactive)), [
      'A',
    ]);
    await expectLater(
      repository.setActive(found.info.target, isActive: true),
      throwsCode('conflict'),
    );

    expect(
      (await categories.list())
          .firstWhere((item) => item.id == category)
          .productCount,
      1,
    );
    await expectLater(
      categories.create('$tag DECORAÇÃO'),
      throwsCode('duplicate'),
    );
    final listed = (await categories.list()).firstWhere(
      (item) => item.id == category,
    );
    await categories.rename((id: category, version: listed.version), '$tag cz');
    await categories.remove(category);
    expect(
      await names(const ProductFilters(category: (id: null, name: 'sem'))),
      containsAll(['A', 'B']),
    );
  });

  test(
    'CA-M010-14: editar, informar custo e recalcular, com histórico',
    () async {
      final id = await repository.create(
        manual(
          'custo',
          technical: TechnicalData(
            printerId: printerId,
            printerName: '$tag impressora',
            pieces: 3,
            printMinutes: 60,
            preparationMinutes: 0,
            finishingMinutes: 0,
            assemblyMinutes: 0,
            failureRate: d('0.00'),
            extraCosts: d('0.00'),
            materials: [
              (
                materialTypeId: type,
                materialName: '$tag tipo',
                rollId: null,
                rollLabel: null,
                weight: d('12.50'),
                costPerKg: null,
              ),
            ],
          ),
        ),
      );
      var found = await repository.find(id);
      expect(found.technical!.materials.single.weight, d('12.50'));
      expect(found.costing, isNull);
      final old = found.info.target;

      await repository.setCost(found.info.target, d('6.123456789'));
      found = await repository.find(id);
      expect(found.unitCost, d('6.123456789'));

      final snapshot = costing();
      await repository.recalculate(found.info.target, snapshot, null);
      found = await repository.find(id);
      expect(found.costOrigin, CostOrigin.recalculation);
      expect(found.unitCost, snapshot.cost.unitCost);
      expect(found.salePrice, d('30.00'));
      expect(found.costing!.quote, snapshot.quote);

      await repository.recalculate(found.info.target, snapshot, d('41.90'));
      found = await repository.find(id);
      expect(found.salePrice, d('41.90'));

      final history = await repository.costHistory(id, 1);
      expect(history.items.map((item) => item.reason), [
        CostReason.recalculation,
        CostReason.manual,
      ]);
      expect(history.items.last.newCost, d('6.123456789'));
      expect(history.items.last.changedBy, isNotNull);

      await expectLater(
        repository.update(old, manual('custo')),
        throwsCode('conflict'),
      );
      await repository.update(found.info.target, (
        details: details('custo editado', price: '33.00'),
        simulationId: null,
        costOrigin: found.costOrigin,
        unitCost: found.unitCost,
        suggestedPrice: found.suggestedPrice,
        fees: found.fees,
        technical: found.technical,
        costing: found.costing,
      ));
      final edited = await repository.find(id);
      expect(edited.name, '$tag custo editado');
      expect(edited.salePrice, d('33.00'));
      expect(edited.costing, isNotNull);

      // A cópia leva composição, custo e origem.
      final seed = productFromCopy(edited);
      final copyId = await repository.create((
        details: details('cópia'),
        simulationId: null,
        costOrigin: seed.costOrigin,
        unitCost: seed.unitCost,
        suggestedPrice: seed.suggestedPrice,
        fees: seed.fees,
        technical: seed.technical,
        costing: seed.costing,
      ));
      expect((await repository.find(copyId)).unitCost, edited.unitCost);

      // CA-M010-11: informar descarta a composição e registra o anterior.
      await repository.setCost(edited.info.target, d('7.000000'));
      final informed = await repository.find(id);
      expect(informed.costing, isNull);
      expect(informed.costOrigin, CostOrigin.manual);
      expect(informed.technical, isNotNull);
      final latest = (await repository.costHistory(id, 1)).items.first;
      expect(latest.previousCost, edited.unitCost);
      expect(published.map((change) => change.id), containsAll([id, copyId]));
    },
  );

  test('CA-M010-13: produto vendido não é excluído, e pode inativar', () async {
    final id = await repository.create(manual('vendido'));
    final totals = {
      'gross': '30.00',
      'discount': '0.00',
      'net': '30.00',
      'commission': '0.00',
      'tax': '0.00',
      'fixed_fee_total': '0.00',
      'product_cost': '5.00',
      'extra_packaging': '0.00',
      'shipping': '0.00',
      'profit': '25.00',
    };
    final sale = await client.rpc<String>(
      'create_sale',
      params: {
        'p_sale': {
          'sold_on': '2026-12-01',
          'status': 'pending',
          'sales_channel_id': channelId,
          'sales_channel_name': '$tag canal',
          'commission_percent': '0.00',
          'tax_percent': '0.00',
          'fixed_fee': '0.00',
          'units': 1,
          ...totals,
        },
        'p_items': [
          {
            'product_id': id,
            'product_name': '$tag vendido',
            'quantity': 1,
            'unit_price': '30.00',
            'unit_cost': '5',
            'list_price': '30.00',
            'estimated_unit_profit': '25',
            ...totals,
          },
        ],
      },
    );
    addTearDown(() => client.from('sales').delete().eq('id', sale));

    await expectLater(repository.remove(id), throwsCode('inUse'));
    final found = await repository.find(id);
    await repository.setActive(found.info.target, isActive: false);

    await client.from('sales').delete().eq('id', sale);
    await repository.remove(id);
    await expectLater(repository.find(id), throwsCode('notFound'));
    await expectLater(repository.remove(id), throwsCode('notFound'));
  });
}
