import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../channels/channels_fakes.dart' show channelInput;
import '../materials/materials_app.dart' show tapOn, smallScreen;
import '../printers/printers_fakes.dart' show printerInput;
import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';
import 'products_app.dart';

void main() {
  late ProductWorld world;
  late String shopee;

  setUp(() {
    world = newWorld();
    String channel(String name, String commission) => world.channels.add(
      channelInput(name, commission: commission, basis: FixedFeeBasis.perUnit),
    );
    shopee = channel('Shopee', '14.00');
    channel('Mercado Livre', '30.00');
  });

  Finder field(String label) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(CfField)),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.pumpAndSettle();
    await tester.enterText(field(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> pickChannel(WidgetTester tester, String name) async {
    await tapOn(
      tester,
      find.descendant(
        of: find.widgetWithText(CfSelectField, 'Canal de referência'),
        matching: find.byType(InkWell),
      ),
    );
    await tapOn(tester, find.text(name).last);
  }

  ProductSeed manual({
    String? sku = 'VAS-1',
    ProductFees? saved,
    TechnicalData? technicalData,
  }) => ProductSeed(
    name: 'Vaso',
    sku: sku,
    isActive: true,
    costOrigin: CostOrigin.manual,
    unitCost: d('10'),
    salePrice: d('30.00'),
    fees: saved ?? fees(channelId: shopee),
    technical: technicalData,
  );

  testWidgets('RF-M010-04: cadastra digitando o custo, sem dados técnicos', (
    tester,
  ) async {
    await openProducts(tester, world, location: '/products/new');
    await type(tester, 'Nome', 'Vaso');
    await type(tester, 'SKU (opcional)', 'VAS-1');
    await type(tester, 'Custo por peça', '10,5');
    await pickChannel(tester, 'Shopee');
    await type(tester, 'Preço de venda', '30');
    await tapOn(tester, find.text('Salvar produto'));

    final input = world.products.created.single;
    expect(input.details.name, 'Vaso');
    expect(input.unitCost, d('10.500000'));
    expect(input.costOrigin, CostOrigin.manual);
    expect(input.fees.channelId, shopee);
    expect(input.technical, isNull);
    expect(find.text('Produto salvo.'), findsOneWidget);
    expect(find.text('Lucro estimado'), findsOneWidget);
  });

  testWidgets('RF-M010-04: recusa o que falta, junto aos campos', (
    tester,
  ) async {
    await openProducts(tester, world, location: '/products/new');
    await tapOn(tester, find.text('Salvar produto'));
    expect(find.text('Preencha este campo.'), findsWidgets);
    expect(find.text('Escolha o canal.'), findsOneWidget);
    expect(world.products.created, isEmpty);
  });

  testWidgets('RF-M010-04: dados técnicos opcionais vão completos', (
    tester,
  ) async {
    world.materials.addType('PLA', '110');
    await openProducts(tester, world, location: '/products/new');
    await type(tester, 'Nome', 'Vaso');
    await type(tester, 'Custo por peça', '10');
    await pickChannel(tester, 'Shopee');
    await type(tester, 'Preço de venda', '30');
    await tapOn(tester, find.text('Incluir dados técnicos'));
    await tapOn(tester, find.text('Salvar produto'));
    expect(find.text('Escolha a impressora.'), findsOneWidget);
    expect(find.text('Escolha o material.'), findsOneWidget);

    await tapOn(tester, find.text('Remover dados técnicos'));
    await tapOn(tester, find.text('Salvar produto'));
    expect(world.products.created.single.technical, isNull);
  });

  testWidgets('CA-M010-10: trocar o canal muda o mínimo e a margem na hora, '
      'sem mudar o custo', (tester) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id/edit');
    // (10 + 4) ÷ 0,80
    expect(find.text(formatMoney(d('17.5'))), findsOneWidget);
    await pickChannel(tester, 'Mercado Livre');
    // (10 + 4) ÷ 0,64
    expect(find.text(formatMoney(d('21.88'))), findsOneWidget);
    expect(find.text(formatMoney(d('10'))), findsOneWidget);
  });

  testWidgets('RN-010-09: preço abaixo do custo mostra o prejuízo', (
    tester,
  ) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id/edit');
    await type(tester, 'Preço de venda', '8');
    expect(find.text('Prejuízo'), findsOneWidget);
  });

  testWidgets('RF-M010-04: edição grava os dados técnicos com os nomes', (
    tester,
  ) async {
    final pla = world.materials.addType('PLA', '110');
    final printer = world.printers.add(printerInput('A1 Mini'));
    final data = technical();
    final id = world.products.add(
      manual(
        technicalData: TechnicalData(
          printerId: printer,
          printerName: 'A1 Mini',
          pieces: data.pieces,
          printMinutes: data.printMinutes,
          preparationMinutes: data.preparationMinutes,
          finishingMinutes: data.finishingMinutes,
          assemblyMinutes: data.assemblyMinutes,
          failureRate: data.failureRate,
          extraCosts: data.extraCosts,
          materials: [
            (
              materialTypeId: pla,
              materialName: 'PLA',
              rollId: null,
              rollLabel: null,
              weight: d('120.00'),
              costPerKg: null,
            ),
          ],
        ),
      ),
    );
    await openProducts(tester, world, location: '/products/$id/edit');
    await type(tester, 'Peças no lote', '8');
    await tapOn(tester, find.text('Salvar alterações'));

    final saved = world.products.updated.single.technical!;
    expect(saved.pieces, 8);
    expect(saved.printMinutes, 330);
    expect(saved.materials.single.materialName, 'PLA');
    expect(saved.materials.single.weight, d('120.00'));
  });

  testWidgets('RF-M010-05: edita sem mudar custo nem origem', (tester) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id');
    await tapOn(tester, find.text('Editar'));
    await type(tester, 'Nome', 'Vaso grande');
    await tapOn(tester, find.text('Salvar alterações'));

    expect(world.products.updated.single.unitCost, d('10'));
    expect(world.products.items[id]!.name, 'Vaso grande');
    expect(find.text('Alterações salvas.'), findsOneWidget);
    expect(find.byTooltip('Ações do produto'), findsOneWidget);
  });

  testWidgets('CA-M010-04: SKU repetido aparece no campo', (tester) async {
    world.products.add(manual(sku: 'ABC-1'));
    final id = world.products.add(manual(sku: null));
    await openProducts(tester, world, location: '/products/$id/edit');
    await type(tester, 'SKU (opcional)', 'abc-1');
    await tapOn(tester, find.text('Salvar alterações'));
    expect(find.text('Já existe um produto com este SKU.'), findsOneWidget);
  });

  testWidgets('CA-M010-14: no conflito, recarregar traz o salvo', (
    tester,
  ) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id/edit');
    await type(tester, 'Nome', 'Meu');
    world.products.save(id, manual(sku: 'OUTRO'));
    await tapOn(tester, find.text('Salvar alterações'));
    await tapOn(tester, find.text('Recarregar'));
    expect(
      tester.widget<TextField>(field('SKU (opcional)')).controller!.text,
      'OUTRO',
    );
  });

  testWidgets('RN-M010-08: sair com alteração pergunta se é para descartar', (
    tester,
  ) async {
    await openProducts(tester, world);
    await tapOn(tester, find.byTooltip('Novo produto'));
    await type(tester, 'Nome', 'Vaso');
    await tapOn(tester, find.byTooltip('Fechar'));
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tapOn(tester, find.text('Descartar e sair'));
    expect(find.text('Nenhum produto ainda'), findsOneWidget);
  });

  testWidgets('RF-M010-05: duplicar abre a cópia com o custo editável e sem '
      'SKU', (tester) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id');
    await tapOn(tester, find.byTooltip('Ações do produto'));
    await tapOn(tester, find.text('Duplicar'));
    await tapOn(tester, find.text('Salvar produto'));

    final input = world.products.created.single;
    expect(input.details.name, 'Vaso (cópia)');
    expect(input.details.sku, isNull);
    expect(input.unitCost, d('10.000000'));
    expect(world.products.items, hasLength(2));
  });

  testWidgets('RF-M010-05: cópia com composição leva o custo, sem editar os '
      'técnicos', (tester) async {
    final original = product(savedFees: fees(channelId: shopee));
    final id = world.products.add(original);
    await openProducts(tester, world, location: '/products/new?from=$id');
    expect(find.textContaining('Para mudar os dados técnicos'), findsOneWidget);
    await tapOn(tester, find.text('Salvar produto'));
    final input = world.products.created.single;
    expect(input.costing, isNotNull);
    expect(input.unitCost, original.unitCost);
  });

  testWidgets('RF-M010-10: sem dados técnicos, avisa que as taxas mudaram e '
      'atualiza', (tester) async {
    final id = world.products.add(
      manual(
        saved: fees(channelId: shopee, commission: '9.00'),
      ),
    );
    await openProducts(tester, world, location: '/products/$id/edit');
    await tapOn(tester, find.text('Atualizar taxas do canal'));
    expect(find.text('As taxas do canal mudaram.'), findsNothing);
    await tapOn(tester, find.text('Salvar alterações'));
    expect(world.products.updated.single.fees.commission, d('14.00'));
  });

  testWidgets('RN-M010-07: regras mais novas não são editadas nem '
      'duplicadas', (tester) async {
    final base = product();
    final id = world.products.add(
      ProductSeed(
        name: 'Novo formato',
        isActive: true,
        costOrigin: base.costOrigin,
        unitCost: base.unitCost,
        salePrice: base.salePrice,
        fees: base.fees,
        technical: base.technical,
        costing: newerRules(base.costing!),
      ),
    );
    final router = await openProducts(
      tester,
      world,
      location: '/products/$id/edit',
    );
    expect(find.text('Atualize o aplicativo para editar'), findsOneWidget);
    router.go('/products/new?from=$id');
    await tester.pumpAndSettle();
    expect(find.text('Atualize o aplicativo para duplicar'), findsOneWidget);
  });

  testWidgets('RF-M010-05: falha ao salvar mantém o digitado', (tester) async {
    final id = world.products.add(manual());
    await openProducts(tester, world, location: '/products/$id/edit');
    await type(tester, 'Nome', 'Meu');
    world.products.failWrite = const AppError(AppErrorCode.unavailable);
    await tapOn(tester, find.text('Salvar alterações'));
    expect(find.text('Tentar salvar de novo'), findsOneWidget);
    expect(find.text('Meu'), findsOneWidget);
  });

  testWidgets('RNF-M003-01: formulário em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    final id = world.products.add(manual(technicalData: technical()));
    await openProducts(tester, world, location: '/products/$id/edit');
    expect(tester.takeException(), isNull);
  });
}
