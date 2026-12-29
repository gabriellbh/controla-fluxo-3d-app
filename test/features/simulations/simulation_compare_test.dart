import 'package:controla_fluxo_3d/features/simulations/presentation/compare/comparison_table.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart' show Checkbox;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show tapOn, smallScreen;
import 'simulation_fixtures.dart';
import 'simulations_app.dart';
import 'simulations_fakes.dart';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  String add(String name, {int pieces = 4, int day = 22}) =>
      world.simulations.add(
        exampleSnapshot(
          name: name,
          current: draft(pieces: pieces),
        ),
        createdAt: '2026-12-${day}T12:00:00+00:00',
      );

  Future<void> select(WidgetTester tester, List<String> names) async {
    await tapOn(tester, find.byTooltip('Comparar simulações'));
    for (final name in names) {
      await tapOn(tester, find.text(name));
    }
  }

  CfButton button(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(CfButton, label));

  testWidgets('RF-M009-07: botão, contagem, mínimo de 2 e máximo de 4', (
    tester,
  ) async {
    for (var i = 1; i <= 5; i++) {
      add('Peça $i', day: 10 + i);
    }
    await openSimulations(tester, world);
    await select(tester, ['Peça 5']);

    expect(find.text('Escolha de 2 a 4'), findsOneWidget);
    expect(find.text('Selecione ao menos 2.'), findsOneWidget);
    expect(button(tester, 'Comparar').onPressed, isNull);

    for (final name in ['Peça 4', 'Peça 3', 'Peça 2']) {
      await tapOn(tester, find.text(name));
    }
    expect(find.text('Comparar 4 simulações'), findsOneWidget);
    expect(find.text('Limite de 4 simulações.'), findsOneWidget);
    await tapOn(tester, find.text('Peça 1'));
    expect(find.text('Comparar 4 simulações'), findsOneWidget);
    expect(
      tester.widgetList<Checkbox>(find.byType(Checkbox)).last.onChanged,
      isNull,
    );

    await tapOn(tester, find.byTooltip('Fechar a seleção'));
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('RN-M009-04: a seleção se mantém na busca e na volta da '
      'comparação, e se perde em outra aba', (tester) async {
    add('Vaso', day: 11);
    add('Chaveiro', day: 12);
    final router = await openSimulations(tester, world);
    await select(tester, ['Vaso']);
    await tester.enterText(find.byType(CfSearchField), 'chave');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Chaveiro'));
    await tapOn(tester, find.text('Comparar 2 simulações'));

    expect(find.text('Comparar simulações'), findsOneWidget);
    expect(find.bySemanticsLabel('Vaso, referência'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Comparar 2 simulações'), findsOneWidget);

    router.go('/more');
    await tester.pumpAndSettle();
    router.go('/simulations');
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('CA-M009-17: o leitor de tela ouve nome, estado e contagem', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    add('Vaso', day: 11);
    add('Chaveiro', day: 12);
    await openSimulations(tester, world);
    await select(tester, ['Vaso']);

    expect(
      find.semantics.byLabel(RegExp('Vaso')),
      isSemantics(isChecked: true),
    );
    expect(
      find.semantics.byLabel(RegExp('Chaveiro')),
      isSemantics(isChecked: false),
    );
    await tapOn(tester, find.text('Chaveiro'));
    expect(
      find.bySemanticsLabel(RegExp('Comparar 2 simulações')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('RF-M009-07: toque longo começa a seleção', (tester) async {
    add('Vaso');
    await openSimulations(tester, world);
    await tester.longPress(find.text('Vaso'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('RF-M009-07: "Comparar com outras" já marca a aberta', (
    tester,
  ) async {
    add('Vaso');
    await openSimulations(tester, world);
    await tapOn(tester, find.text('Vaso'));
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    await tapOn(tester, find.text('Comparar com outras'));

    expect(find.text('Escolha de 2 a 4'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  Future<GoRouter> compare(WidgetTester tester, String ids) async {
    final router = await openSimulations(tester, world);
    router.push('/simulations/compare?ids=$ids').ignore();
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('CA-M009-06: três simulações em 360 px com fonte em 200%, com '
      'diferenças, destaques e rótulos fixos', (tester) async {
    final semantics = tester.ensureSemantics();
    smallScreen(tester);
    final ids = [add('Base'), add('Duas', pieces: 2), add('Oito', pieces: 8)];
    await compare(tester, ids.join(','));

    expect(tester.takeException(), isNull);
    expect(find.text('Comparar simulações'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^Custo por peça, Duas, .*diferença \+R\$'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^Tempo do lote, Duas, .*igual$')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('^Custo por peça, Oito, .*menor custo')),
      findsOneWidget,
    );

    final label = find.text('Custo por peça').last;
    final before = tester.getTopLeft(label).dx;
    await tapOn(tester, find.text('Ver a coluna Oito'));
    expect(tester.getTopLeft(label).dx, before);
    expect(
      find.descendant(
        of: find.byType(ComparisonTable),
        matching: find.text('Oito'),
      ),
      findsWidgets,
    );
    semantics.dispose();
  });

  testWidgets('RF-M009-08: a que não existe mais é informada', (tester) async {
    final ids = [add('A'), add('B')];
    await compare(
      tester,
      '${ids.join(',')},00000000-0000-4000-8000-000000000999',
    );
    expect(find.text('1 simulação não existe mais.'), findsOneWidget);
    expect(find.byType(ComparisonTable), findsOneWidget);
  });

  testWidgets('RF-M009-08: endereço com menos de duas válidas', (tester) async {
    final id = add('A');
    await compare(tester, '$id,$id,abc');
    expect(
      find.text('Escolha de 2 a 4 simulações para comparar.'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Ver simulações'));
    expect(find.text('A'), findsOneWidget);
  });
}
