import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn, smallScreen;
import '../simulations/simulation_fixtures.dart' show d;
import 'product_fixtures.dart';
import 'products_app.dart';

void main() {
  late ProductWorld world;

  setUp(() => world = newWorld());

  Future<void> open(WidgetTester tester, String id, String page) =>
      openProducts(tester, world, location: '/products/$id/$page');

  testWidgets('RF-M010-06: informar custo avisa o descarte e grava', (
    tester,
  ) async {
    final id = world.products.add(product());
    await openProducts(tester, world, location: '/products/$id');
    await tapOn(tester, find.byTooltip('Ações do produto'));
    await tapOn(tester, find.text('Informar custo'));
    expect(find.textContaining('A composição atual será'), findsOneWidget);
    expect(find.text('Custo atual'), findsOneWidget);

    await tapOn(tester, find.text('Salvar custo'));
    expect(find.text('Preencha este campo.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '12,5');
    await tapOn(tester, find.text('Salvar custo'));
    expect(world.products.costs, [d('12.500000')]);
    expect(find.text('Custo informado.'), findsOneWidget);
  });

  testWidgets('RF-M010-06: falha ao informar mantém o digitado', (
    tester,
  ) async {
    final id = world.products.add(product());
    await open(tester, id, 'cost');
    world.products.failWrite = const AppError(AppErrorCode.unavailable);
    await tester.enterText(find.byType(TextField), '12');
    await tapOn(tester, find.text('Salvar custo'));
    expect(find.textContaining('O custo não foi salvo.'), findsOneWidget);
    expect(find.text('Tentar salvar de novo'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(world.products.costs, isEmpty);
  });

  testWidgets('RN-M010-07: regras mais novas pedem atualização', (
    tester,
  ) async {
    final id = world.products.add(withNewerRules(product()));
    final router = await openProducts(
      tester,
      world,
      location: '/products/$id/cost',
    );
    expect(
      find.text('Atualize o aplicativo para informar o custo'),
      findsOneWidget,
    );
    router.go('/products/$id/recalculate');
    await tester.pumpAndSettle();
    expect(find.text('Atualize o aplicativo para recalcular'), findsOneWidget);
  });

  group('recalcular', () {
    /// Os cadastros de hoje iguais aos que o produto de exemplo usou, com o
    /// material custando [cost] por quilo.
    Future<ProductSeed> registered({bool composed = true}) =>
        world.registered(composed: composed);

    Finder apply() => find.widgetWithText(CfButton, 'Aplicar custo');

    bool enabled(WidgetTester tester) =>
        tester.widget<CfButton>(apply()).onPressed != null;

    testWidgets('CA-M010-05: mostra antes e depois; o preço só muda se '
        'marcado', (tester) async {
      final id = world.products.add(await registered());
      world.setMaterialCost('220');
      await open(tester, id, 'recalculate');

      expect(find.text('O que mudou nos cadastros'), findsOneWidget);
      expect(find.text('Custo por peça'), findsOneWidget);
      expect(find.text('Preço mínimo'), findsOneWidget);
      await tapOn(tester, apply());
      expect(world.products.recalculated.single.salePrice, isNull);
      expect(find.text('Custo recalculado.'), findsOneWidget);
    });

    testWidgets('CA-M010-05: marcada, o novo sugerido vai junto', (
      tester,
    ) async {
      final id = world.products.add(await registered());
      world.setMaterialCost('220');
      await open(tester, id, 'recalculate');
      await tapOn(tester, find.byType(Checkbox));
      await tapOn(tester, apply());
      final saved = world.products.recalculated.single;
      expect(saved.salePrice, saved.costing.quote.suggested.price);
    });

    testWidgets('RF-M010-06: sem diferença, não há o que aplicar', (
      tester,
    ) async {
      final id = world.products.add(await registered());
      await open(tester, id, 'recalculate');
      expect(find.text('O custo já está atualizado.'), findsOneWidget);
      expect(enabled(tester), isFalse);
    });

    testWidgets('RF-M010-06: na primeira vez, sem composição, calcula', (
      tester,
    ) async {
      final id = world.products.add(await registered(composed: false));
      await open(tester, id, 'recalculate');
      expect(find.text('Preço sugerido'), findsOneWidget);
      expect(enabled(tester), isTrue);
    });

    testWidgets('RF-M010-06: rolo arquivado pede substituto', (tester) async {
      final id = world.products.add(await registered());
      await world.archivePrinter();
      await open(tester, id, 'recalculate');
      expect(
        find.text('Escolha um substituto para continuar.'),
        findsOneWidget,
      );
      expect(enabled(tester), isFalse);
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(CfSelectField),
          matching: find.byType(InkWell),
        ),
      );
      await tapOn(tester, find.text('Outra'));
      expect(find.text('Custo por peça'), findsOneWidget);
      expect(enabled(tester), isTrue);
    });

    testWidgets('RF-M010-06: sem valor no cadastro, explica a pendência', (
      tester,
    ) async {
      final id = world.products.add(await registered(composed: false));
      world.setMaterialCost(null);
      await open(tester, id, 'recalculate');
      expect(find.byType(CfNote), findsWidgets);
      expect(enabled(tester), isFalse);
    });

    testWidgets('RF-M010-06: sem valor atual, o salvo é mantido', (
      tester,
    ) async {
      final id = world.products.add(await registered());
      world.setMaterialCost(null);
      await open(tester, id, 'recalculate');
      expect(find.textContaining('O valor salvo será mantido'), findsOneWidget);
    });

    testWidgets('RNF-M003-01: recalcular em 360 px com fonte em 200%', (
      tester,
    ) async {
      smallScreen(tester);
      final id = world.products.add(await registered());
      world.setMaterialCost('220');
      await open(tester, id, 'recalculate');
      expect(tester.takeException(), isNull);
    });
  });
}
