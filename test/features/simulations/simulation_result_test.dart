import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
import 'simulation_form_cubit_test.dart' show Seed, seed;
import 'simulations_app.dart';

/// Sem rolo nem material usado antes, nenhum tipo vem escolhido.
Future<void> chooseDefaultCost(WidgetTester tester) async {
  await tapOn(tester, find.text('Escolher'));
  await tapOn(tester, find.text('Custo padrão de PLA'));
}

/// O exemplo da 007, digitado.
Future<void> fillExample(WidgetTester tester) async {
  await chooseDefaultCost(tester);
  await app.type(tester, 'Peso usado', '120');
  await app.type(tester, 'Horas', '5');
  await app.type(tester, 'Minutos', '30');
  for (var i = 0; i < 3; i++) {
    await tapOn(tester, find.byTooltip('Aumentar Peças no lote'));
  }
  await tapOn(tester, find.text('Trabalho e extras'));
  for (var i = 0; i < 3; i++) {
    await tester.enterText(
      find
          .descendant(
            of: find.widgetWithText(CfField, 'Minutos'),
            matching: find.byType(TextField),
          )
          .at(i + 1),
      '10',
    );
  }
  await app.type(tester, 'Outros custos do lote', '2,00');
  await tester.pumpAndSettle();
}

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

  Finder bar() => find.byType(CfSummaryBar);
  Finder inBar(String text) =>
      find.descendant(of: bar(), matching: find.text(text));

  testWidgets('CA-M008-01: o exemplo da 007 mostra os seis valores', (
    tester,
  ) async {
    await open(tester);
    await fillExample(tester);

    expect(inBar('R\$\u00a010,20'), findsOneWidget);
    expect(inBar('R\$\u00a028,40'), findsOneWidget);

    await tapOn(tester, bar());
    expect(find.text('Resultado'), findsOneWidget);
    for (final value in [
      'R\$\u00a017,76',
      'R\$\u00a09,68',
      'R\$\u00a08,52',
      '29,99%',
    ]) {
      expect(find.text(value), findsWidgets, reason: value);
    }
    expect(
      find.text('Dá para descontar até R\$\u00a010,64 sem prejuízo'),
      findsOneWidget,
    );
    expect(find.text('Custo do lote'), findsOneWidget);
    expect(find.text('Custo por grama'), findsOneWidget);
  });

  testWidgets('RF-M008-08: modo e percentual editáveis na folha', (
    tester,
  ) async {
    await open(tester);
    await fillExample(tester);
    await tapOn(tester, bar());

    await app.type(tester, 'Margem desejada', '40');
    expect(find.text('Ajustado'), findsOneWidget);
    expect(inBar('R\$\u00a028,40'), findsNothing);

    await tapOn(tester, find.text('Markup'));
    expect(fieldNamed('Margem desejada'), findsNothing);
    expect(find.text('Falta 1 dado'), findsNothing);
    await app.type(tester, 'Markup', '100');
    expect(inBar('—'), findsNothing);
  });

  testWidgets('CA-M008-04: com dado faltando, o resumo conta, a lista diz o '
      'quê e tocar leva ao campo', (tester) async {
    await open(tester);
    await chooseDefaultCost(tester);
    expect(inBar('Faltam 2 dados'), findsOneWidget);
    expect(find.text('Informe o tempo de impressão.'), findsNothing);

    await tapOn(tester, bar());
    expect(
      find.textContaining('O preço aparece assim que estes dados'),
      findsOneWidget,
    );
    expect(find.text('Informe o peso do material 1.'), findsOneWidget);
    await tapOn(tester, find.text('Informe o tempo de impressão.').last);

    expect(
      tester.widget<TextField>(fieldNamed('Horas')).focusNode!.hasFocus,
      isTrue,
    );
    expect(find.text('Informe o tempo de impressão.'), findsOneWidget);
  });

  testWidgets('RF-M008-09: parâmetro sem cadastro traz o atalho', (
    tester,
  ) async {
    world.settings.energy = (tariff: null, updatedOn: null, notes: null);
    await open(tester);
    await fillExample(tester);

    expect(inBar('Falta 1 dado'), findsOneWidget);
    await tapOn(tester, bar());
    expect(find.text('O valor do kWh não está configurado.'), findsOneWidget);
    expect(find.text('Abrir Energia'), findsOneWidget);
  });

  testWidgets('RF-M008-09: erro só no preço mantém o custo', (tester) async {
    world.channels.channels[ids.shopee] = (
      name: 'Shopee',
      input: null,
      version: 2,
      isDefault: true,
      archived: false,
    );
    await open(tester);
    await fillExample(tester);
    await tapOn(tester, bar());

    expect(find.text('Informe a margem.'), findsOneWidget);
    expect(find.text('Abrir canal'), findsWidgets);
  });

  testWidgets('RF-M008-09: sem impressora, o caminho é cadastrar', (
    tester,
  ) async {
    world.printers.printers.clear();
    await open(tester);
    expect(find.text('Cadastre uma impressora para simular.'), findsOneWidget);
  });

  testWidgets('RN-M008-03: anuncia custo e preço 1 s depois da última '
      'mudança', (tester) async {
    await open(tester);
    await fillExample(tester);
    await tester.pump(const Duration(seconds: 2));
    tester.takeAnnouncements();

    await tester.enterText(fieldNamed('Peso usado'), '121');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(fieldNamed('Peso usado'), '122');
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeAnnouncements(), isEmpty);
    await tester.pump(const Duration(milliseconds: 200));

    final said = tester.takeAnnouncements().single.message;
    expect(said, startsWith('Custo por peça R\$'));
    expect(said, contains('Preço sugerido R\$'));
  });

  testWidgets('CA-M008-03: com impressora, canal e uma simulação anterior, '
      'o preço só pede peso e tempo', (tester) async {
    world.simulations.last = (materialTypeId: ids.pla, rollId: null);
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await app.type(tester, 'Horas', '5');

    expect(inBar('—'), findsNothing);
    expect(find.textContaining('Falta'), findsNothing);
  });
}
