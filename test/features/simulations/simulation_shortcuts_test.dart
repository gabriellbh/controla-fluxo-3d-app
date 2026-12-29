import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
import '../printers/printers_fakes.dart';
import 'simulation_form_cubit_test.dart' show Seed, seed;
import 'simulation_result_test.dart' show fillExample;
import 'simulations_app.dart';

void main() {
  late SimulationWorld world;
  late Seed ids;

  setUp(() {
    world = SimulationWorld(SessionHarness());
    ids = seed(world);
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSimulations(tester, world);
    await tapOn(tester, find.byTooltip('Nova simulação'));
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  bool focused(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).focusNode!.hasFocus;

  Finder inBar(String text) =>
      find.descendant(of: find.byType(CfSummaryBar), matching: find.text(text));

  Future<void> fromList(WidgetTester tester, String shortcut) async {
    await tapOn(tester, find.byType(CfSummaryBar));
    await tapOn(tester, find.text(shortcut));
  }

  testWidgets('CA-M008-05: o atalho da tarifa abre no campo, e voltar '
      'recalcula com o digitado intacto (CA-M006-06)', (tester) async {
    world.settings.energy = (tariff: null, updatedOn: null, notes: null);
    await open(tester);
    await fillExample(tester);

    await fromList(tester, 'Abrir Energia');
    expect(focused(tester, 'Tarifa de energia'), isTrue);
    world.settings.energy = (
      tariff: Decimal('0.950000'),
      updatedOn: '2026-12-29',
      notes: null,
    );
    await back(tester);

    expect(inBar('R\$\u00a028,40'), findsOneWidget);
    expect(
      tester.widget<TextField>(fieldNamed('Peso usado')).controller!.text,
      '120,00',
    );
  });

  testWidgets('CA-M008-10: completar a impressora devolve o resultado sem '
      'perder o digitado', (tester) async {
    final complete = world.printers.printers[ids.printer]!;
    world.printers.printers[ids.printer] = (
      input: printerInput('A1 Mini', price: '2400.00', hours: null),
      version: 1,
      isDefault: true,
      estimated: false,
      archived: false,
    );
    await open(tester);
    await fillExample(tester);

    await fromList(tester, 'Abrir impressora');
    expect(find.text('Editar impressora'), findsOneWidget);
    expect(focused(tester, 'Vida útil (opcional)'), isTrue);
    world.printers.printers[ids.printer] = complete;
    await back(tester);

    expect(inBar('R\$\u00a028,40'), findsOneWidget);
  });

  testWidgets('RF-M008-06: manutenção, mão de obra, tipo e canal abrem o '
      'formulário certo', (tester) async {
    world.settings.maintenance = (
      mode: .direct,
      costPerHour: null,
      monthlyBudget: null,
      monthlyHours: null,
    );
    world.settings.labor = (costPerHour: null);
    await open(tester);
    await fillExample(tester);

    await fromList(tester, 'Abrir Manutenção');
    expect(find.text('Manutenção'), findsWidgets);
    expect(fieldNamed('Valor por hora'), findsOneWidget);
    await back(tester);

    await fromList(tester, 'Abrir Mão de obra');
    expect(find.text('Mão de obra'), findsWidgets);
    await back(tester);
    expect(inBar('Faltam 2 dados'), findsOneWidget);
  });

  testWidgets('RF-M008-06: tipo sem custo padrão abre a edição do tipo', (
    tester,
  ) async {
    world.materials.types.clear();
    world.materials.addType('PLA');
    await open(tester);
    await fillExample(tester);

    await fromList(tester, 'Editar tipo');
    expect(find.text('Salvar tipo'), findsOneWidget);
    await back(tester);
    expect(find.text('Nova simulação'), findsOneWidget);
  });

  testWidgets('RF-M008-03: "Cadastrar novo rolo" abre o formulário e volta', (
    tester,
  ) async {
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await tapOn(tester, find.text('Escolher'));
    await tapOn(tester, find.text('Cadastrar novo rolo'));
    expect(find.text('Novo rolo'), findsOneWidget);
    await back(tester);

    expect(find.text('Nova simulação'), findsOneWidget);
    expect(
      tester.widget<TextField>(fieldNamed('Peso usado')).controller!.text,
      '120,00',
    );
  });

  testWidgets('RF-M008-15: a seção de energia tem os atalhos', (tester) async {
    await open(tester);
    await tapOn(tester, find.text('Energia e máquina'));
    await tapOn(tester, find.widgetWithText(CfButton, 'Abrir impressora'));
    expect(find.text('Editar impressora'), findsOneWidget);
    await back(tester);
    await tapOn(tester, find.widgetWithText(CfButton, 'Abrir Energia'));
    expect(focused(tester, 'Tarifa de energia'), isTrue);
  });

  testWidgets('RF-M008-06: canal não configurado abre na comissão', (
    tester,
  ) async {
    world.channels.channels[ids.shopee] = (
      name: 'Shopee',
      input: null,
      version: 2,
      isDefault: true,
      archived: false,
    );
    await open(tester);
    await tapOn(tester, find.text('Canal').first);
    await tapOn(tester, find.text('Abrir canal'));
    expect(focused(tester, 'Comissão'), isTrue);
  });
}
