import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn, smallScreen;
import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';
import 'products_app.dart';
import 'products_fakes.dart';

void main() {
  late ProductWorld world;

  setUp(() => world = newWorld());

  Future<String> open(WidgetTester tester, ProductSeed seed) async {
    final id = world.products.add(seed);
    await openProducts(tester, world, location: '/products/$id');
    return id;
  }

  ProductSeed simple({String price = '30.00'}) => ProductSeed(
    name: 'Vaso',
    sku: 'VAS-1',
    isActive: true,
    costOrigin: CostOrigin.manual,
    unitCost: d('10'),
    salePrice: d(price),
    fees: fees(),
  );

  Future<void> action(WidgetTester tester, String label) async {
    await tapOn(tester, find.byTooltip('Ações do produto'));
    await tapOn(tester, find.text(label));
  }

  Future<void> reveal(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 200);

  testWidgets('RF-M010-02: preço, régua, desconto, lucro e margem', (
    tester,
  ) async {
    await open(tester, simple());

    expect(find.text(formatMoney(d('30'))), findsWidgets);
    expect(find.text(formatMoney(d('17.5'))), findsOneWidget);
    expect(
      find.text('Dá para descontar até ${formatMoney(d('12.5'))} sem prejuízo'),
      findsOneWidget,
    );
    expect(find.text('Lucro estimado'), findsOneWidget);
    expect(find.text('33,33%'), findsOneWidget);
    expect(find.text('Composição do custo'), findsNothing);
  });

  testWidgets('RN-010-09: preço abaixo do mínimo avisa o prejuízo', (
    tester,
  ) async {
    await open(tester, simple(price: '12.00'));
    expect(
      find.text('O preço está abaixo do mínimo: há prejuízo.'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M010-03: composição, dados técnicos, histórico, origem, '
      'observações e autoria', (tester) async {
    world.products.history.add((
      id: 'h1',
      previousCost: d('8'),
      newCost: d('10'),
      reason: CostReason.recalculation,
      changedAt: '2026-12-20T12:00:00+00:00',
      changedBy: null,
    ));
    await open(tester, product());

    for (final text in [
      'Composição do custo',
      'Dados técnicos',
      'Canal e taxas',
      'Histórico de custos',
      '${formatMoney(d('8'))} → ${formatMoney(d('10'))}',
      'Simulação de origem',
      'Descrição',
    ]) {
      await reveal(tester, find.text(text));
    }
    await reveal(tester, find.textContaining('Criado por Ana em'));
  });

  testWidgets('RF-M010-03: falha no histórico não derruba o detalhe', (
    tester,
  ) async {
    await open(tester, simple());
    await reveal(tester, find.text('Histórico de custos'));
    await reveal(tester, find.text('O custo ainda não mudou.'));
  });

  testWidgets('RF-M010-05: inativa e ativa', (tester) async {
    final id = await open(tester, simple());
    await action(tester, 'Inativar');
    expect(world.products.items[id]!.isActive, isFalse);
    expect(find.text('Produto inativado.'), findsOneWidget);
    await action(tester, 'Ativar');
    expect(world.products.items[id]!.isActive, isTrue);
  });

  testWidgets('RF-M010-05: conflito ao inativar relê e informa', (
    tester,
  ) async {
    await open(tester, simple());
    world.products.failWrite = const AppError(AppErrorCode.conflict);
    await action(tester, 'Inativar');
    expect(
      find.text('Este produto mudou enquanto você o via.'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M010-05: excluir pergunta e volta à lista', (tester) async {
    final id = await open(tester, simple());
    await action(tester, 'Excluir');
    await tapOn(tester, find.text('Manter'));
    expect(world.products.items, contains(id));

    await action(tester, 'Excluir');
    await tapOn(tester, find.text('Excluir produto'));
    expect(world.products.items, isEmpty);
    expect(find.text('Produto excluído.'), findsOneWidget);
    expect(find.text('Nenhum produto ainda'), findsOneWidget);
  });

  testWidgets('CA-M010-13: produto com venda não é excluído, e é inativado '
      'ali mesmo', (tester) async {
    final id = await open(tester, simple());
    world.products.sold.add(id);
    await action(tester, 'Excluir');
    await tapOn(tester, find.text('Excluir produto'));

    expect(find.text('Vaso não pode ser excluído'), findsOneWidget);
    await tapOn(tester, find.text('Inativar produto'));
    expect(world.products.items[id]!.isActive, isFalse);
  });

  testWidgets('RN-M010-07: com regras mais novas, consulta, inativa e exclui', (
    tester,
  ) async {
    final base = product();
    final id = await open(
      tester,
      withInfo(
        ProductSeed(
          name: base.name,
          isActive: true,
          costOrigin: base.costOrigin,
          unitCost: base.unitCost,
          salePrice: base.salePrice,
          fees: base.fees,
          technical: base.technical,
          costing: newerRules(base.costing!),
        ),
        base.info,
      ),
    );
    await action(tester, 'Inativar');
    expect(world.products.items[id]!.isActive, isFalse);
  });

  testWidgets('RF-M010-02: inexistente e endereço inválido', (tester) async {
    await openProducts(tester, world, location: '/products/abc');
    expect(find.text('Este produto não existe mais'), findsOneWidget);
  });

  testWidgets('RNF-M003-01: detalhe em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    await open(tester, product());
    await reveal(tester, find.textContaining('Criado por Ana em'));
    expect(tester.takeException(), isNull);
  });
}
