import 'package:controla_fluxo_3d/app/area_routes.dart';
import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/more/more_page.dart';
import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/features/auth/domain/account.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_app.dart';
import '../../features/auth/auth_fakes.dart';

const _id = '0b6e4c1a-9f3d-4a2b-8c7e-5d1f2a3b4c5d';

/// Área falsa: lista longa, um detalhe por `id` e um formulário.
AppArea _area(String label, String path, AreaPlace place) => AppArea(
  path: path,
  label: label,
  icon: AppIcons.products,
  place: place,
  summary: place == AreaPlace.more
      ? (context) => Text('Resumo de $label')
      : null,
  builder: (context) => Scaffold(
    body: ListView(
      children: [
        Text('Lista de $label'),
        TextButton(
          onPressed: () => context.push('$path/$_id'),
          child: Text('Abrir em $label'),
        ),
        TextButton(
          onPressed: () => context.push('$path/new'),
          child: Text('Criar em $label'),
        ),
        for (var i = 0; i < 60; i++) SizedBox(height: 48, child: Text('$i')),
      ],
    ),
  ),
  routes: (root) => [
    formRoute(
      root,
      path: 'new',
      builder: (context, state) => Scaffold(body: Text('Novo em $label')),
    ),
    recordRoute(
      missingTitle: 'Este registro não existe mais',
      backLabel: 'Ver a lista',
      listPath: path,
      builder: (context, id) =>
          Scaffold(appBar: AppBar(), body: Text('Detalhe de $label')),
    ),
  ],
);

final _areas = [
  _area('Início', '/home', AreaPlace.tab),
  _area('Simulações', '/simulations', AreaPlace.tab),
  _area('Vendas', '/sales', AreaPlace.tab),
  _area('Produtos', '/products', AreaPlace.tab),
  _area('Relatórios', '/reports', AreaPlace.more),
  _area('Materiais', '/materials', AreaPlace.more),
  _area('Impressoras', '/printers', AreaPlace.more),
  _area('Configurações', '/settings', AreaPlace.more),
];

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  Finder tab(String label) =>
      find.descendant(of: find.byType(CfNavBar), matching: find.text(label));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .pixels;

  testWidgets('RF-M003-01: a barra segue a ordem e abre na primeira aba', (
    tester,
  ) async {
    await pumpApp(tester, h, areas: _areas);

    expect(
      tester.widget<CfNavBar>(find.byType(CfNavBar)).items.map((i) => i.label),
      ['Início', 'Simulações', 'Vendas', 'Produtos', 'Mais'],
    );
    expect(find.text('Lista de Início'), findsOneWidget);
  });

  testWidgets(
    'CA-M003-01: as oito áreas em até dois toques a partir do Início',
    (tester) async {
      await pumpApp(tester, h, areas: _areas);

      for (final label in ['Simulações', 'Vendas', 'Produtos', 'Início']) {
        await tap(tester, tab(label));
        expect(find.text('Lista de $label'), findsOneWidget);
      }
      for (final label in [
        'Relatórios',
        'Materiais',
        'Impressoras',
        'Configurações',
      ]) {
        await tap(tester, tab('Mais'));
        expect(find.text('Resumo de $label'), findsOneWidget);
        await tap(tester, find.text(label));
        expect(find.text('Lista de $label'), findsOneWidget);
        expect(find.byType(CfNavBar), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(MorePage), findsOneWidget);
      }
    },
  );

  testWidgets('RF-M003-02: cada aba guarda a pilha e a rolagem', (
    tester,
  ) async {
    await pumpApp(tester, h, areas: _areas);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scrolled = offset(tester);
    expect(scrolled, greaterThan(0));

    await tap(tester, tab('Vendas'));
    await tap(tester, find.text('Abrir em Vendas'));
    await tap(tester, tab('Início'));
    expect(offset(tester), scrolled);

    await tap(tester, tab('Vendas'));
    expect(find.text('Detalhe de Vendas'), findsOneWidget);
  });

  testWidgets(
    'RF-M003-02: tocar na aba atual volta à primeira tela e ao topo',
    (tester) async {
      await pumpApp(tester, h, areas: _areas);
      await tap(tester, find.text('Abrir em Início'));
      await tap(tester, tab('Início'));
      expect(find.text('Lista de Início'), findsOneWidget);
      expect(find.text('Detalhe de Início'), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tap(tester, tab('Início'));
      expect(offset(tester), 0);
    },
  );

  testWidgets('RF-M003-02: em "Mais", volta da área para "Mais"', (
    tester,
  ) async {
    await pumpApp(tester, h, areas: _areas);
    await tap(tester, tab('Mais'));
    await tap(tester, find.text('Materiais'));
    await tap(tester, tab('Mais'));

    expect(find.byType(MorePage), findsOneWidget);
    expect(find.text('Lista de Materiais'), findsNothing);
  });

  testWidgets('RF-M003-04: o formulário cobre a barra', (tester) async {
    await pumpApp(tester, h, areas: _areas);
    await tap(tester, find.text('Criar em Início'));

    expect(find.text('Novo em Início'), findsOneWidget);
    expect(find.byType(CfNavBar), findsNothing);
  });

  testWidgets('RF-M003-06: com uma só aba, não há barra', (tester) async {
    await pumpApp(
      tester,
      h,
      areas: [_area('Materiais', '/materials', AreaPlace.more)],
    );

    expect(find.byType(CfNavBar), findsNothing);
    expect(find.text('Materiais'), findsOneWidget);
    expect(find.text('Relatórios'), findsNothing);
    expect(find.text('Trocar senha'), findsOneWidget);
  });

  testWidgets('RF-M003-06: só aparece o que está na lista', (tester) async {
    await pumpApp(tester, h, areas: [_area('Vendas', '/sales', AreaPlace.tab)]);

    expect(
      tester.widget<CfNavBar>(find.byType(CfNavBar)).items.map((i) => i.label),
      ['Vendas', 'Mais'],
    );
    expect(find.text('Lista de Vendas'), findsOneWidget);
  });

  testWidgets('RF-M003-05: endereço desconhecido tem tela e volta', (
    tester,
  ) async {
    final router = await pumpApp(tester, h, areas: _areas);
    router.go('/nada/aqui');
    await tester.pumpAndSettle();
    expect(find.text('Página não encontrada'), findsWidgets);

    await tap(tester, find.text('Voltar ao início'));
    expect(find.text('Lista de Início'), findsOneWidget);
  });

  testWidgets('RF-M003-05: id que não é UUID é registro inexistente', (
    tester,
  ) async {
    final router = await pumpApp(tester, h, areas: _areas);
    router.go('/sales/123');
    await tester.pumpAndSettle();
    expect(find.text('Este registro não existe mais'), findsOneWidget);
    expect(
      find.text('Pode ter sido excluído por outra pessoa.'),
      findsOneWidget,
    );

    await tap(tester, find.text('Ver a lista'));
    expect(find.text('Lista de Vendas'), findsOneWidget);
  });

  testWidgets('CA-M002-06: outra conta recria as telas das áreas', (
    tester,
  ) async {
    await pumpApp(tester, h, areas: _areas);
    final first = tester.element(find.text('Lista de Início'));
    h.cubit.enter(const Account(id: 'u2', email: 'bia@example.test'));
    await tester.pumpAndSettle();

    expect(tester.element(find.text('Lista de Início')), isNot(same(first)));
  });
}
