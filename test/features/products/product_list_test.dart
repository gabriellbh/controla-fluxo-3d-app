import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/default_printer_pending.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn, smallScreen;
import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';
import 'products_app.dart';

void main() {
  late ProductWorld world;

  setUp(() => world = newWorld());

  String add(
    String name, {
    String? sku,
    String price = '30.00',
    String cost = '10',
    bool isActive = true,
    CategoryRef? category,
  }) => world.products.add(
    ProductSeed(
      name: name,
      sku: sku,
      category: category,
      isActive: isActive,
      costOrigin: CostOrigin.manual,
      unitCost: d(cost),
      salePrice: d(price),
      fees: fees(),
    ),
  );

  test('RF-M010-01: a barra mostra Simulações, Produtos e Mais', () {
    final areas = appAreas(
      world.h.forms,
      printers: (
        printers: world.printers,
        types: world.materials.typeRepository,
        settings: world.settings,
        changes: world.materials.changes,
        forms: world.h.forms,
      ),
      materials: (
        types: world.materials.typeRepository,
        rolls: world.materials.rollRepository,
        changes: world.materials.changes,
        forms: world.h.forms,
      ),
      settings: (
        settings: world.settings,
        channels: world.channels,
        changes: world.materials.changes,
        forms: world.h.forms,
        defaultPrinter: defaultPrinterPending(world.printers),
      ),
      simulations: world.deps,
      products: world.productDeps,
    );
    expect(
      [
        for (final area in areas)
          if (area.place == AreaPlace.tab) area.label,
      ],
      ['Simulações', 'Produtos'],
    );
  });

  testWidgets('RF-M010-01: a linha mostra nome, SKU, custo, preço, margem e '
      'situação', (tester) async {
    add('Vaso', sku: 'VAS-1');
    add('Luminária', isActive: false, price: '72.00');
    await openProducts(tester, world);

    expect(find.text('Vaso'), findsOneWidget);
    expect(find.text('VAS-1'), findsOneWidget);
    expect(find.text(formatMoney(d('30'))), findsOneWidget);
    // 30 − 10 − 20% − 4 = 10
    expect(
      find.text('Custo ${formatMoney(d('10'))} · margem 33,33%'),
      findsOneWidget,
    );
    expect(find.text('Inativo'), findsOneWidget);
  });

  testWidgets('RF-M010-01: busca por nome ou SKU', (tester) async {
    add('Vaso', sku: 'VAS-1');
    add('Chaveiro', sku: 'CHA-9');
    await openProducts(tester, world);
    await tester.enterText(find.byType(CfSearchField), 'cha-9');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Chaveiro'), findsOneWidget);
    expect(find.text('Vaso'), findsNothing);
  });

  testWidgets('RF-M010-01: filtra por situação e categoria, com "Sem '
      'categoria"', (tester) async {
    world.categories.items.add((
      id: 'c1',
      name: 'Decoração',
      version: 1,
      productCount: 1,
    ));
    add('Vaso', category: (id: 'c1', name: 'Decoração'));
    add('Chaveiro');
    await openProducts(tester, world);

    await tapOn(tester, find.byType(CfFilterButton));
    await tapOn(tester, find.text('Sem categoria'));
    await tapOn(tester, find.text('Ativo'));
    await tapOn(tester, find.text('Ver produtos'));
    expect(find.text('Chaveiro'), findsOneWidget);
    expect(find.text('Vaso'), findsNothing);
    final filters = world.products.queries.last.filters;
    expect(filters.category!.id, isNull);
    expect(filters.status, ProductStatus.active);
  });

  testWidgets('RF-M010-01: ordena', (tester) async {
    add('B', price: '10.00');
    add('A', price: '50.00');
    await openProducts(tester, world);
    for (final (label, sort) in [
      ('Nome', ProductSort.name),
      ('Menor custo', ProductSort.costAsc),
      ('Maior preço', ProductSort.priceDesc),
    ]) {
      await tapOn(tester, find.byType(CfChip).last);
      await tapOn(tester, find.text(label).last);
      expect(world.products.queries.last.filters.sort, sort);
    }
  });

  testWidgets('RF-M010-01: vazio, falha e tentar de novo', (tester) async {
    world.products.failRead = const AppError(AppErrorCode.unavailable);
    await openProducts(tester, world);
    expect(find.text('Não foi possível carregar os produtos'), findsOneWidget);

    world.products.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhum produto ainda'), findsOneWidget);
  });

  testWidgets('RNF-M003-01: 360 px com fonte em 200% sem estouro', (
    tester,
  ) async {
    smallScreen(tester);
    world.products.add(productFromCopy(product()));
    add('Um produto com um nome bem comprido para quebrar', isActive: false);
    await openProducts(tester, world);
    expect(tester.takeException(), isNull);
  });
}
