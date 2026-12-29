import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter/material.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn;
import '../simulations/simulations_fakes.dart';
import 'product_fixtures.dart';
import 'products_app.dart';

void main() {
  late ProductWorld world;

  setUp(() => world = newWorld());

  String add({SimulationStatus status = SimulationStatus.approved}) =>
      world.simulations.add(exampleSnapshot(status: status));

  SimulationStatus statusOf(String id) =>
      world.simulations.records[id]!.snapshot.details.status;

  Future<void> openSimulation(WidgetTester tester, String id) =>
      openProducts(tester, world, location: '/simulations/$id');

  /// O detalhe monta a lista aos poucos.
  Future<void> reveal(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> create(WidgetTester tester, String label) async {
    await reveal(tester, label);
    await tapOn(tester, find.text(label));
  }

  testWidgets('RF-M010-04, CA-M010-01: cria do detalhe, com o custo da '
      'simulação, e abre o produto', (tester) async {
    final id = add();
    await openSimulation(tester, id);
    await create(tester, 'Criar produto');
    expect(find.textContaining('não mudam aqui'), findsOneWidget);
    expect(find.text('Custo por peça'), findsNothing);
    expect(find.text('Dados técnicos'), findsNothing);
    await tapOn(tester, find.text('Salvar produto'));

    final saved = world.products.items.values.single;
    final costing = world.simulations.records[id]!.snapshot.costing;
    expect(saved.unitCost.value, costing.cost.unitCost.value);
    expect(compareDecimals(saved.salePrice, costing.quote.suggested.price), 0);
    expect(saved.simulation?.id, id);
    expect(find.byTooltip('Ações do produto'), findsOneWidget);
  });

  testWidgets('CA-M010-09: em análise, desistir mantém; salvar aprova', (
    tester,
  ) async {
    final id = add(status: SimulationStatus.underReview);
    await openSimulation(tester, id);
    await create(tester, 'Aprovar e criar produto');
    await tapOn(tester, find.byTooltip('Fechar'));
    expect(statusOf(id), SimulationStatus.underReview);
    expect(world.products.items, isEmpty);

    await create(tester, 'Aprovar e criar produto');
    await tapOn(tester, find.text('Aprovar e salvar'));
    expect(statusOf(id), SimulationStatus.approved);
    expect(world.products.items, hasLength(1));
  });

  testWidgets('RN-M010-09: simulação alterada antes de salvar não grava e '
      'pede para recarregar', (tester) async {
    final id = add();
    await openSimulation(tester, id);
    await create(tester, 'Criar produto');
    final before = world.simulations.records[id]!;
    await world.simulations.setStatus(
      before.info.target,
      SimulationStatus.approved,
    );
    await tapOn(tester, find.text('Salvar produto'));
    expect(find.text('A simulação foi alterada'), findsOneWidget);
    expect(world.products.items, isEmpty);

    await tapOn(tester, find.text('Recarregar'));
    await tapOn(tester, find.text('Salvar produto'));
    expect(world.products.items, hasLength(1));
  });

  testWidgets('RF-M010-11: avisa os já originados e lista no detalhe', (
    tester,
  ) async {
    final id = add();
    final origin = (id: id, name: 'Suporte de fone');
    world.products
      ..add(product(origin: origin, name: 'Item 1'))
      ..add(product(origin: origin, name: 'Item 2', isActive: false));
    await openSimulation(tester, id);
    await reveal(tester, 'Item 2 (inativo)');
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('Item 2 (inativo)'), findsOneWidget);

    await create(tester, 'Criar produto');
    expect(find.text('Esta simulação já originou 2 produtos.'), findsOneWidget);
    await tapOn(tester, find.text('Item 1'));
    expect(find.byTooltip('Ações do produto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M010-11: com o digitado, o link pergunta antes de sair', (
    tester,
  ) async {
    final id = add();
    world.products.add(
      product(origin: (id: id, name: 'Suporte de fone'), name: 'Item 1'),
    );
    await openSimulation(tester, id);
    await create(tester, 'Criar produto');
    await tapOn(tester, find.text('Inativo'));
    await tapOn(tester, find.text('Item 1'));
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tapOn(tester, find.text('Continuar editando'));
    expect(find.text('Salvar produto'), findsOneWidget);
  });

  testWidgets('RF-M010-11: do produto criado volta à simulação de origem', (
    tester,
  ) async {
    final id = add();
    final productId = world.products.add(
      product(origin: (id: id, name: 'Suporte de fone'), name: 'Item 1'),
    );
    await openProducts(tester, world, location: '/products/$productId');
    await tester.scrollUntilVisible(
      find.text('Suporte de fone'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(tester, find.text('Suporte de fone'));
    expect(find.byTooltip('Ações da simulação'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M010-11: a exclusão informa quantos continuam', (
    tester,
  ) async {
    final id = add();
    final origin = (id: id, name: 'Suporte de fone');
    world.products
      ..add(product(origin: origin, name: 'Item 1'))
      ..add(product(origin: origin, name: 'Item 2'));
    await openSimulation(tester, id);
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    await tapOn(tester, find.text('Excluir'));
    expect(
      find.textContaining(
        'Ela originou 2 produtos, que continuam no catálogo.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('RN-M010-09: sem conseguir contar, não bloqueia', (tester) async {
    final id = add();
    world.products.failRead = const AppError(AppErrorCode.unavailable);
    await openSimulation(tester, id);
    await reveal(tester, 'Não foi possível carregar os produtos originados.');
    expect(
      find.text('Não foi possível carregar os produtos originados.'),
      findsOneWidget,
    );
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    await tapOn(tester, find.text('Excluir'));
    expect(
      find.textContaining('Os produtos originados dela continuam'),
      findsOneWidget,
    );
    expect(find.text('Excluir simulação'), findsOneWidget);
  });
}
