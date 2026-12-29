import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn, smallScreen;
import 'products_app.dart';

void main() {
  late ProductWorld world;

  setUp(() => world = newWorld());

  Finder inDialog() => find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );

  Future<void> save(WidgetTester tester, String name, String button) async {
    await tester.enterText(inDialog(), name);
    await tapOn(tester, find.text(button));
  }

  Future<void> open(WidgetTester tester) =>
      openProducts(tester, world, location: '/products/categories');

  testWidgets('RF-M010-07: lista com a contagem, cria e renomeia', (
    tester,
  ) async {
    world.categories.add('Decoração', productCount: 3);
    await open(tester);
    expect(find.text('3 produtos'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Nova categoria'));
    await save(tester, 'Acessórios', 'Criar categoria');
    expect(find.text('Acessórios'), findsOneWidget);
    expect(find.text('Categoria criada.'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Renomear Acessórios'));
    await save(tester, 'Peças', 'Salvar');
    expect(find.text('Peças'), findsOneWidget);
    expect(find.text('Acessórios'), findsNothing);
  });

  testWidgets('RF-M010-07: nome repetido aparece no campo', (tester) async {
    world.categories.add('Decoração');
    await open(tester);
    await tapOn(tester, find.byTooltip('Nova categoria'));
    await save(tester, 'DECORAÇÃO', 'Criar categoria');
    expect(find.text('Já existe uma categoria com este nome.'), findsOneWidget);
    await save(tester, '', 'Criar categoria');
    expect(find.text('Preencha este campo.'), findsOneWidget);
    expect(world.categories.items, hasLength(1));
  });

  testWidgets('RF-M010-07: excluir em uso informa a contagem', (tester) async {
    world.categories.add('Decoração', productCount: 2);
    await open(tester);
    await tapOn(tester, find.byTooltip('Excluir Decoração'));
    expect(find.text('2 produtos ficarão sem categoria.'), findsOneWidget);
    await tapOn(tester, find.text('Manter'));
    expect(world.categories.items, hasLength(1));

    await tapOn(tester, find.byTooltip('Excluir Decoração'));
    await tapOn(tester, find.text('Excluir categoria'));
    expect(world.categories.items, isEmpty);
    expect(find.text('Nenhuma categoria cadastrada'), findsOneWidget);
  });

  testWidgets('RF-M010-07: falha na leitura permite tentar de novo', (
    tester,
  ) async {
    world.categories.failRead = const AppError(AppErrorCode.unavailable);
    await open(tester);
    world.categories.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhuma categoria cadastrada'), findsOneWidget);
  });

  testWidgets('RF-M010-07: criar dentro do cadastro já escolhe', (
    tester,
  ) async {
    await openProducts(tester, world, location: '/products/new');
    await tapOn(
      tester,
      find.descendant(
        of: find.widgetWithText(CfSelectField, 'Categoria'),
        matching: find.byType(InkWell),
      ),
    );
    await tapOn(tester, find.text('Nova categoria'));
    await save(tester, 'Vasos', 'Criar categoria');
    expect(
      tester
          .widget<CfSelectField>(
            find.widgetWithText(CfSelectField, 'Categoria'),
          )
          .value,
      'Vasos',
    );
  });

  testWidgets('RF-M010-07: os filtros abrem a tela de categorias', (
    tester,
  ) async {
    await openProducts(tester, world);
    await tapOn(tester, find.byType(CfFilterButton));
    await tapOn(tester, find.text('Gerenciar categorias'));
    expect(find.text('Nenhuma categoria cadastrada'), findsOneWidget);
  });

  testWidgets('RNF-M003-01: categorias em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    world.categories.add('Uma categoria com o nome bem comprido mesmo');
    await open(tester);
    await tapOn(tester, find.byTooltip('Nova categoria'));
    expect(tester.takeException(), isNull);
  });
}
