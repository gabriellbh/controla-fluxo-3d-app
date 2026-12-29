import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' hide type;
import 'simulations_app.dart';
import 'simulations_fakes.dart';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  Future<(GoRouter, String)> open(
    WidgetTester tester, {
    SimulationStatus status = SimulationStatus.underReview,
  }) async {
    // Alta, para o aviso do topo continuar montado.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final id = world.simulations.add(exampleSnapshot(status: status));
    final router = await openSimulations(tester, world);
    await tapOn(tester, find.text('Suporte de fone'));
    return (router, id);
  }

  Future<void> menu(WidgetTester tester) =>
      tapOn(tester, find.byTooltip('Ações da simulação'));

  SimulationStatus statusOf(String id) =>
      world.simulations.records[id]!.snapshot.details.status;

  testWidgets('RF-M009-04: em análise, "Aprovar" e "Editar" ficam visíveis', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Aprovar'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Nova simulação'), findsNothing);

    await menu(tester);
    expect(find.text('Voltar para Em análise'), findsNothing);
    for (final label in ['Nova simulação', 'Duplicar', 'Excluir']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('CA-M009-13: aprovada volta para Em análise', (tester) async {
    final (_, id) = await open(tester, status: SimulationStatus.approved);
    expect(find.text('Aprovar'), findsNothing);
    await menu(tester);
    await tapOn(tester, find.text('Voltar para Em análise'));

    expect(statusOf(id), SimulationStatus.underReview);
    expect(find.text('Simulação em análise.'), findsOneWidget);
    expect(find.text('Aprovar'), findsOneWidget);
  });

  testWidgets('RF-M009-04: "Editar" abre o formulário e volta ao detalhe', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, find.text('Editar'));
    expect(find.text('Editar simulação'), findsOneWidget);
    await tapOn(tester, find.text('Salvar alterações'));
    expect(find.byTooltip('Ações da simulação'), findsOneWidget);
  });

  testWidgets('RF-M009-04: "Duplicar" abre a cópia', (tester) async {
    await open(tester);
    await menu(tester);
    await tapOn(tester, find.text('Duplicar'));
    await tapOn(tester, find.text('Peça'));
    expect(find.text('Suporte de fone (cópia)'), findsWidgets);
  });

  testWidgets('RF-M009-04: excluir pergunta; "Manter" não apaga', (
    tester,
  ) async {
    final (_, id) = await open(tester);
    await menu(tester);
    await tapOn(tester, find.text('Excluir'));
    expect(find.text('Excluir a simulação Suporte de fone?'), findsOneWidget);
    await tapOn(tester, find.text('Manter'));
    expect(world.simulations.records, contains(id));

    await menu(tester);
    await tapOn(tester, find.text('Excluir'));
    await tapOn(tester, find.text('Excluir simulação'));
    expect(world.simulations.records, isEmpty);
    expect(find.text('Simulação excluída.'), findsOneWidget);
    expect(find.text('Nenhuma simulação ainda'), findsOneWidget);
  });

  testWidgets('RF-M009-04: excluir o que já não existe é excluído', (
    tester,
  ) async {
    await open(tester);
    await menu(tester);
    await tapOn(tester, find.text('Excluir'));
    world.simulations.records.clear();
    await tapOn(tester, find.text('Excluir simulação'));
    expect(find.text('Simulação excluída.'), findsOneWidget);
  });

  for (final code in [AppErrorCode.unknownResult, AppErrorCode.unavailable]) {
    testWidgets('RF-M009-04: excluir com ${code.name} mantém o detalhe', (
      tester,
    ) async {
      await open(tester);
      world.simulations.failWrite = code;
      await menu(tester);
      await tapOn(tester, find.text('Excluir'));
      await tapOn(tester, find.text('Excluir simulação'));

      expect(find.text(code.message), findsOneWidget);
      expect(find.byTooltip('Ações da simulação'), findsOneWidget);
    });
  }

  testWidgets('RF-M009-04: conflito ao mudar a situação relê', (tester) async {
    final (_, id) = await open(tester);
    world.simulations.failWrite = AppErrorCode.conflict;
    // Sem rolar: o aviso fica acima do botão.
    await tester.tap(find.text('Aprovar'));
    await tester.pumpAndSettle();

    expect(find.text(AppErrorCode.conflict.message), findsOneWidget);
    expect(statusOf(id), SimulationStatus.underReview);
  });
}
