import 'dart:async';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_form_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show smallScreen, tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
import 'simulation_form_cubit_test.dart' show Seed, seed;
import 'simulations_app.dart';

void main() {
  late SimulationWorld world;
  late Seed ids;

  setUp(() {
    world = SimulationWorld(SessionHarness());
    ids = seed(world);
  });

  Future<void> open(WidgetTester tester, {bool tall = true}) async {
    if (tall) {
      tester.view.physicalSize = const Size(800, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await openSimulations(tester, world);
    await tapOn(tester, find.byTooltip('Nova simulação'));
  }

  Future<void> section(WidgetTester tester, String title) =>
      tapOn(tester, find.text(title));

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).controller!.text;

  testWidgets('RF-M008-02: abre em Impressão, com impressora e canal padrão, '
      'na ordem da spec', (tester) async {
    await open(tester);

    expect(find.text('A1 Mini'), findsOneWidget);
    expect(find.text('Shopee · 14,00% + 6,00%'), findsOneWidget);
    expect(find.text('Sem nome'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text).first).dy;
    expect(top('Material'), lessThan(top('Peso usado')));
    expect(top('Peso usado'), lessThan(top('Tempo de impressão do lote')));
    expect(top('Tempo de impressão do lote'), lessThan(top('Peças no lote')));
    expect(top('Peças no lote'), lessThan(top('Impressora')));
  });

  testWidgets('RF-M008-01: cada seção abre, fecha e resume o que tem', (
    tester,
  ) async {
    await open(tester);
    await section(tester, 'Peça');
    await app.type(tester, 'Nome da peça', 'Suporte de fone');
    await section(tester, 'Peça');
    expect(find.text('Suporte de fone'), findsOneWidget);
    expect(find.widgetWithText(CfField, 'Nome da peça'), findsNothing);

    await section(tester, 'Trabalho e extras');
    expect(textOf(tester, 'Outros custos do lote'), '0,00');
    await section(tester, 'Trabalho e extras');
    expect(
      find.text('Reserva 5,00% · Embalagem R\$\u00a01,50'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M008-03: folha de material com tipo, rolo, custo padrão e '
      'busca', (tester) async {
    world.materials.addRoll(
      ids.pla,
      brand: 'Nortefil',
      color: 'preto',
      weight: '1000.00',
      price: '110.00',
    );
    final petg = world.materials.addType('PETG');
    world.materials.addRoll(petg, brand: 'Camada', color: 'azul');
    await open(tester);

    await tapOn(tester, find.text('Escolher'));
    expect(find.text('Escolher material'), findsOneWidget);
    await tapOn(tester, find.widgetWithText(CfChip, 'PLA'));
    expect(find.text('Custo padrão de PLA'), findsOneWidget);
    expect(find.text('Rolo Nortefil, 1.000\u00a0g'), findsOneWidget);
    expect(find.text('R\$\u00a00,1100/g'), findsNWidgets(2));
    expect(find.text('PETG azul'), findsNothing);

    await tester.enterText(find.byType(EditableText).last, 'camada');
    await tester.pumpAndSettle();
    expect(find.text('PETG azul'), findsOneWidget);
    expect(find.text('Custo padrão de PLA'), findsNothing);

    await tester.enterText(find.byType(EditableText).last, '');
    await tester.pumpAndSettle();
    await tapOn(tester, find.widgetWithText(CfChip, 'PLA'));
    await tapOn(tester, find.text('PLA preto'));
    expect(find.text('PLA preto · Nortefil'), findsOneWidget);
    expect(find.text('Rolo · R\$\u00a00,1100/g'), findsOneWidget);
  });

  testWidgets('RF-M008-03: adicionar e remover materiais, com peso total', (
    tester,
  ) async {
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await tapOn(tester, find.text('Adicionar outro material'));
    await app.type(tester, 'Peso usado 2', '30,5');

    expect(find.text('150,5\u00a0g'), findsOneWidget);
    await tapOn(tester, find.text('Remover material 1'));
    expect(textOf(tester, 'Peso usado'), '30,50');
    expect(find.text('Peso total'), findsNothing);
  });

  testWidgets('RF-M008-04: a sugestão tem origem; focar sem digitar não cria '
      'ajuste; digitar marca e volta', (tester) async {
    await open(tester);
    await section(tester, 'Energia e máquina');
    expect(find.text('Da A1 Mini'), findsOneWidget);
    expect(textOf(tester, 'Potência média'), '80,00');

    await tester.tap(fieldNamed('Potência média'));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('Ajustado'), findsNothing);
    final cubit = tester
        .state<SimulationFormViewState>(find.byType(SimulationForm))
        .cubit;
    expect(cubit.state.values.averagePower, isNull);

    await app.type(tester, 'Potência média', '120');
    expect(find.text('Ajustado'), findsOneWidget);
    await tapOn(tester, find.text('Voltar ao sugerido (80\u00a0W)'));
    expect(find.text('Ajustado'), findsNothing);
    expect(textOf(tester, 'Potência média'), '80,00');
  });

  testWidgets('RF-M008-04: sem sugestão, informado nesta simulação', (
    tester,
  ) async {
    world.printers.printers.clear();
    await open(tester);
    await section(tester, 'Energia e máquina');
    expect(find.text('Informado nesta simulação'), findsOneWidget);
  });

  testWidgets('RF-M008-05: trocar o canal descarta ajustes, avisa e desfaz', (
    tester,
  ) async {
    await open(tester);
    await section(tester, 'Canal');
    await app.type(tester, 'Comissão', '10');

    await tapOn(tester, find.text('Shopee').last);
    await tapOn(tester, find.text('Mercado Livre'));
    expect(
      find.text(
        'As taxas e a margem ajustadas foram trocadas pelas do canal '
        'Mercado Livre.',
      ),
      findsOneWidget,
    );
    expect(textOf(tester, 'Comissão'), '18,00');

    await tapOn(tester, find.text('Desfazer'));
    expect(textOf(tester, 'Comissão'), '10');
    expect(find.text('Ajustado'), findsOneWidget);
  });

  testWidgets('RF-M008-15: energia e máquina, só leitura, com a origem', (
    tester,
  ) async {
    await open(tester);
    await section(tester, 'Energia e máquina');

    expect(find.text('R\$\u00a00,95/kWh'), findsOneWidget);
    expect(find.text('R\$\u00a00,20/h (geral)'), findsOneWidget);
    expect(find.text('R\$\u00a00,40/h'), findsOneWidget);
    expect(
      find.text('R\$\u00a02.400,00 ÷ 6.000\u00a0h da impressora'),
      findsOneWidget,
    );
    // A potência é o único campo digitável da seção.
    expect(find.widgetWithText(CfField, 'Potência média'), findsOneWidget);
    expect(find.widgetWithText(CfField, 'Tarifa de energia'), findsNothing);
    expect(find.widgetWithText(CfField, 'Depreciação por hora'), findsNothing);
  });

  testWidgets('RF-M008-09: levar a um campo abre a seção fechada', (
    tester,
  ) async {
    await open(tester);
    expect(find.widgetWithText(CfField, 'Nome da peça'), findsNothing);
    final state = tester.state<SimulationFormViewState>(
      find.byType(SimulationForm),
    );
    unawaited(state.goTo('name'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(fieldNamed('Nome da peça')).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets('RN-M008-04: mudar um cadastro atualiza a sugestão sem mexer no '
      'digitado', (tester) async {
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    world.settings.energy = (
      tariff: Decimal('1.000000'),
      updatedOn: '2026-12-29',
      notes: null,
    );
    world.materials.changes.publish('settings', 'x');
    await tester.pumpAndSettle();
    await section(tester, 'Energia e máquina');

    expect(find.text('R\$\u00a01,00/kWh'), findsOneWidget);
    expect(textOf(tester, 'Peso usado'), '120');
  });

  testWidgets('CA-M008-08: o formulário cabe em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    world.materials.addRoll(ids.pla, brand: 'Nortefil', color: 'preto');
    await open(tester, tall: false);
    final state = tester.state<SimulationFormViewState>(
      find.byType(SimulationForm),
    );
    for (final section in [
      'name',
      'materials.0.weight',
      'averagePower',
      'extraCosts',
      'commission',
    ]) {
      unawaited(state.goTo(section));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: section);
    }
  });
}
