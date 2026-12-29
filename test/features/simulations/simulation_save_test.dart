import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show smallScreen, tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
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

  Future<void> open(WidgetTester tester, {bool name = true}) async {
    tester.view.physicalSize = const Size(800, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSimulations(tester, world);
    await tapOn(tester, find.byTooltip('Nova simulação'));
    await fillExample(tester);
    if (name) {
      await tapOn(tester, find.text('Peça'));
      await app.type(tester, 'Nome da peça', 'Suporte');
    }
  }

  for (final (label, status) in [
    ('Salvar em análise', SimulationStatus.underReview),
    ('Salvar aprovada', SimulationStatus.approved),
  ]) {
    testWidgets('RF-M008-13: "$label" grava e abre o detalhe', (tester) async {
      await open(tester);
      await tapOn(tester, find.text(label));

      final saved = world.simulations.created.single;
      expect(saved.details.status, status);
      expect(saved.details.name, 'Suporte');
      expect(saved.costing.channelId, ids.shopee);
      expect(find.text('Simulação salva.'), findsOneWidget);
      expect(find.byTooltip('Ações da simulação'), findsOneWidget);
      expect(
        find.text('Aprovar'),
        status == SimulationStatus.underReview ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('RF-M008-13: "Nova simulação" no detalhe abre outra', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, find.text('Salvar aprovada'));
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    await tapOn(tester, find.text('Nova simulação'));
    expect(find.text('Salvar em análise'), findsOneWidget);
  });

  testWidgets('RF-M008-12: sem nome, o diálogo pede e continua', (
    tester,
  ) async {
    await open(tester, name: false);
    await tapOn(tester, find.text('Salvar aprovada'));
    expect(find.text('Dê um nome para salvar'), findsOneWidget);
    await tapOn(tester, find.text('Cancelar'));
    expect(world.simulations.writes, 0);

    await tapOn(tester, find.text('Salvar aprovada'));
    await app.type(tester, 'Nome da peça', 'Chaveiro');
    await tapOn(tester, find.text('Salvar'));
    expect(world.simulations.created.single.details.name, 'Chaveiro');
  });

  testWidgets('RF-M008-12: com pendência, abre a lista e nada é enviado', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, find.text('Impressão'));
    await tapOn(tester, find.text('Impressão'));
    await app.type(tester, 'Peso usado', '');
    await tapOn(tester, find.text('Salvar aprovada'));

    expect(find.text('Informe o peso do material 1.'), findsWidgets);
    expect(find.textContaining('O preço aparece assim que'), findsOneWidget);
    expect(world.simulations.writes, 0);
  });

  testWidgets('RF-M008-12: fonte acima de 140% tem um botão que abre a '
      'escolha (CA-M008-08)', (tester) async {
    world.simulations.failWrite = null;
    await openSimulations(tester, world);
    await tapOn(tester, find.byTooltip('Nova simulação'));
    smallScreen(tester);
    await tester.pumpAndSettle();

    expect(find.text('Salvar em análise'), findsNothing);
    expect(find.text('Salvar'), findsOneWidget);
    await tapOn(tester, find.text('Salvar'));
    // Com pendências, a escolha leva à lista.
    await tapOn(tester, find.text('Salvar aprovada'));
    expect(find.textContaining('O preço aparece assim que'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M008-12: falha mantém o digitado e permite tentar de novo', (
    tester,
  ) async {
    await open(tester);
    world.simulations.failWrite = AppErrorCode.unavailable;
    await tapOn(tester, find.text('Salvar aprovada'));
    expect(find.textContaining('A simulação não foi salva.'), findsOneWidget);
    expect(
      tester.widget<TextField>(fieldNamed('Peso usado')).controller!.text,
      '120,00',
    );

    world.simulations.failWrite = null;
    await tapOn(tester, find.text('Salvar aprovada'));
    expect(world.simulations.created, hasLength(1));
  });

  testWidgets('RF-M008-12: item que não existe mais vira pendência', (
    tester,
  ) async {
    await open(tester);
    world.simulations.failWrite = AppErrorCode.missingReference;
    world.materials.types.clear();
    await tapOn(tester, find.text('Salvar aprovada'));

    expect(
      find.textContaining('Um item escolhido não existe mais.'),
      findsOneWidget,
    );
    expect(
      find.text('O tipo escolhido não está mais disponível.'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M008-12: resultado desconhecido oferece conferir na lista', (
    tester,
  ) async {
    await open(tester);
    world.simulations.failWrite = AppErrorCode.unknownResult;
    await tapOn(tester, find.text('Salvar aprovada'));

    expect(find.text('Não sabemos se a simulação foi salva'), findsOneWidget);
    await tapOn(tester, find.text('Conferir na lista'));
    expect(find.text('Simulações'), findsWidgets);
  });

  testWidgets('RF-M008-12: sessão expirada não diz que salvou', (tester) async {
    await open(tester);
    world.simulations.failWrite = AppErrorCode.sessionExpired;
    await tapOn(tester, find.text('Salvar aprovada'));
    expect(find.text('Simulação salva.'), findsNothing);
    expect(world.simulations.created, isEmpty);
  });
}
