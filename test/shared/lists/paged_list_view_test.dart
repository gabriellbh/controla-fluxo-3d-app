import 'dart:async';

import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/lists/filter_sheet.dart';
import 'package:controla_fluxo_3d/shared/lists/list_search_field.dart';
import 'package:controla_fluxo_3d/shared/lists/paged_list_cubit.dart';
import 'package:controla_fluxo_3d/shared/lists/paged_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'list_fakes.dart';

Future<PagedListCubit<Item, Filters>> _pump(
  WidgetTester tester,
  FakeList list,
) async {
  final cubit = list.cubit();
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: PagedListView<Item, Filters>(
          cubit: cubit,
          header: ListSearchField(cubit: cubit, hint: 'Buscar'),
          emptyTitle: 'Nenhum item',
          emptyMessage: 'Cadastre o primeiro item.',
          createLabel: 'Novo item',
          onCreate: () {},
          emptyFilteredTitle: 'Nenhum item com esses filtros',
          errorTitle: 'Não foi possível carregar os itens',
          itemBuilder: (context, item) => CfListRow(
            title: item.name,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(appBar: AppBar()),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  unawaited(cubit.load());
  await tester.pump();
  return cubit;
}

double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .pixels;

void main() {
  testWidgets('RF-M003-10: carregando mostra blocos no lugar das linhas', (
    tester,
  ) async {
    final list = FakeList(2)..hold = true;
    await _pump(tester, list);
    expect(find.byType(CfSkeleton), findsWidgets);

    list.pending.single.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CfSkeleton), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('RF-M003-11: vazia oferece criar', (tester) async {
    await _pump(tester, FakeList());
    await tester.pumpAndSettle();

    expect(find.text('Nenhum item'), findsOneWidget);
    expect(find.text('Cadastre o primeiro item.'), findsOneWidget);
    expect(find.text('Novo item'), findsOneWidget);
    // RNF-M003-03: sem linhas, o leitor de tela ainda pode atualizar.
    expect(find.bySemanticsLabel('Atualizar'), findsOneWidget);
  });

  testWidgets('RF-M003-11: vazia por filtro resume e limpa', (tester) async {
    final list = FakeList(3);
    final cubit = await _pump(tester, list);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 400));
    await cubit.applyFilters(const Filters(onlyActive: true));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum item com esses filtros'), findsOneWidget);
    expect(
      find.text('Só ativos, busca por “zzz”. Tire um filtro para ver mais.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle();

    expect(find.text('Item 1'), findsOneWidget);
    expect(cubit.state.filters.activeCount, 0);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('RF-M003-10: erro mostra o texto e tenta de novo', (
    tester,
  ) async {
    final list = FakeList(1)
      ..failure = const AppError(AppErrorCode.unavailable);
    await _pump(tester, list);
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar os itens'), findsOneWidget);
    expect(find.text('Verifique sua conexão e tente de novo.'), findsOneWidget);
    list.failure = null;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('RF-M003-12: a busca espera 400 ms sem digitar', (tester) async {
    final list = FakeList(3);
    await _pump(tester, list);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Item');
    await tester.pump(const Duration(milliseconds: 399));
    await tester.enterText(find.byType(TextField), 'Item 2');
    await tester.pump(const Duration(milliseconds: 399));
    expect(list.calls.length, 1);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();

    expect(list.calls.last.search, 'Item 2');
    expect(find.byType(CfListRow), findsOneWidget);
  });

  testWidgets('RF-M003-10, 14: rola, carrega mais e oferece tentar de novo', (
    tester,
  ) async {
    final list = FakeList(45);
    final cubit = await _pump(tester, list);
    await tester.pumpAndSettle();
    list.failure = const AppError(AppErrorCode.unavailable);

    await tester.scrollUntilVisible(
      find.text('Não foi possível carregar mais.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(cubit.state.items.length, 20);
    list.failure = null;
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.pump();
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Item 45'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(cubit.state.items.length, 45);
  });

  testWidgets('RF-M003-13: filtros e rolagem continuam ao voltar do detalhe', (
    tester,
  ) async {
    final cubit = await _pump(tester, FakeList(45));
    await tester.pumpAndSettle();
    await cubit.applyFilters(const Filters(onlyActive: true));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    final scrolled = _offset(tester);

    await tester.tap(find.byType(CfListRow).at(3));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(_offset(tester), scrolled);
    expect(cubit.state.filters.onlyActive, isTrue);
  });

  testWidgets('RNF-M003-03: puxar atualiza, e o leitor tem a ação', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final list = FakeList(3);
    await _pump(tester, list);
    await tester.pumpAndSettle();

    await tester.fling(find.text('Item 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(list.calls.length, 2);

    expect(
      tester.getSemantics(find.text('Item 1')),
      isSemantics(
        customActions: [const CustomSemanticsAction(label: 'Atualizar')],
      ),
    );
    semantics.dispose();
  });

  testWidgets('RF-M003-11: a folha de filtros aplica, limpa e desiste', (
    tester,
  ) async {
    final results = <Filters?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showFilterSheet<Filters>(
                context,
                current: const Filters(onlyActive: true),
                cleared: const Filters(),
                builder: (context, draft, update) => CfChip(
                  label: 'Só ativos',
                  selected: draft.onlyActive,
                  onTap: () => update(Filters(onlyActive: !draft.onlyActive)),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(find.text('Só ativos'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    expect(results.map((f) => f?.onlyActive), [false, false, null]);
  });
}
