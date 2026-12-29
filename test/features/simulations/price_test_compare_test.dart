import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_form_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_app.dart' show tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
import 'simulation_form_cubit_test.dart' show Seed, seed;
import 'simulation_result_test.dart' show fillExample;
import 'simulations_app.dart';
import 'simulations_fakes.dart';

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
    await fillExample(tester);
  }

  Future<void> fromResult(WidgetTester tester, String label) async {
    await tapOn(tester, find.byType(CfSummaryBar));
    await tapOn(tester, find.text(label));
  }

  testWidgets('RF-M008-10: prejuízo é avisado, há atalhos e o formulário não '
      'muda', (tester) async {
    await open(tester);
    final cubit = tester
        .state<SimulationFormViewState>(find.byType(SimulationForm))
        .cubit;
    final before = cubit.state.values;
    await fromResult(tester, 'Testar um preço');

    await app.type(tester, 'Preço para testar', '17');
    expect(find.textContaining('Este preço dá prejuízo.'), findsOneWidget);
    expect(
      find.textContaining('para chegar ao mínimo de R\$\u00a017,76'),
      findsOneWidget,
    );
    expect(find.text('Prejuízo por peça'), findsOneWidget);
    expect(find.text('−R\$\u00a011,40'), findsOneWidget);

    await tapOn(tester, find.text('Usar o sugerido, R\$\u00a028,40'));
    expect(find.textContaining('Este preço dá prejuízo.'), findsNothing);
    expect(find.text('R\$\u00a08,52'), findsOneWidget);
    await tapOn(tester, find.text('Usar o mínimo, R\$\u00a017,76'));
    expect(
      tester
          .widget<TextField>(fieldNamed('Preço para testar'))
          .controller!
          .text,
      '17,76',
    );

    await tapOn(tester, find.byType(CloseButton));
    expect(cubit.state.values, before);
  });

  testWidgets('RF-M008-10: no detalhe, com os valores salvos', (tester) async {
    world.simulations.add(exampleSnapshot());
    await openSimulations(tester, world);
    await tapOn(tester, find.text('Suporte de fone'));
    // Os cadastros mudaram depois de salvar.
    world.channels.channels.clear();
    await tapOn(tester, find.text('Testar um preço'));
    await app.type(tester, 'Preço para testar', '17');

    expect(find.text('−R\$\u00a00,60'), findsOneWidget);
  });

  testWidgets('CA-M008-13: comparar conta os não configurados e escolher um '
      'canal descarta os ajustes com desfazer', (tester) async {
    world.channels.add(channelInput('Zeta'), isDefault: false);
    final blank = world.channels.add(channelInput('Vazio'), isDefault: false);
    world.channels.channels[blank] = (
      name: 'Vazio',
      input: null,
      version: 1,
      isDefault: false,
      archived: false,
    );
    await open(tester);
    await tapOn(tester, find.text('Canal').first);
    await app.type(tester, 'Comissão', '10');
    await fromResult(tester, 'Comparar canais');

    expect(find.text('1 canal não configurado ficou de fora.'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Shopee'), lessThan(top('Mercado Livre')));
    expect(top('Mercado Livre'), lessThan(top('Zeta')));
    expect(find.text('Escolhido'), findsOneWidget);

    // CA-M008-13: o preço passa a ser o da linha.
    final row = tester
        .widgetList<Text>(
          find.descendant(
            of: find.ancestor(
              of: find.text('Mercado Livre'),
              matching: find.byType(InkWell),
            ),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data)
        .toList();
    final suggested = row[row.indexOf('Sugerido') + 1]!;

    await tapOn(tester, find.text('Mercado Livre'));
    expect(find.text('Comparar canais'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CfSummaryBar),
        matching: find.text(suggested),
      ),
      findsOneWidget,
    );
    expect(find.text('Desfazer'), findsOneWidget);
    await tapOn(tester, find.text('Desfazer'));
    expect(
      tester.widget<TextField>(fieldNamed('Comissão')).controller!.text,
      '10',
    );
    expect(
      tester
          .state<SimulationFormViewState>(find.byType(SimulationForm))
          .cubit
          .state
          .values
          .channelId,
      ids.shopee,
    );
  });
}
