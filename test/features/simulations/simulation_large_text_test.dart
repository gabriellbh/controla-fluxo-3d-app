import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show smallScreen, tapOn;
import '../materials/materials_app.dart' as app show type;
import 'simulation_form_cubit_test.dart' show seed;
import 'simulation_result_test.dart' show fillExample;
import 'simulations_app.dart';

void main() {
  testWidgets('CA-M008-08: pendências, resultado, teste de preço, comparação, '
      'rascunho, salvar e detalhe cabem em 360 px com fonte em 200%', (
    tester,
  ) async {
    final world = SimulationWorld(SessionHarness());
    seed(world);
    tester.view.physicalSize = const Size(800, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSimulations(tester, world);
    await tapOn(tester, find.byTooltip('Nova simulação'));
    await fillExample(tester);
    smallScreen(tester);
    await tester.pumpAndSettle();

    void fits(String where) =>
        expect(tester.takeException(), isNull, reason: where);
    Future<void> result() => tapOn(tester, find.byType(CfSummaryBar));

    fits('formulário');
    await result();
    fits('resultado');
    await tapOn(tester, find.text('Testar um preço'));
    await app.type(tester, 'Preço para testar', '17');
    fits('teste de preço');
    await tapOn(tester, find.byType(CloseButton));

    await result();
    await tapOn(tester, find.text('Comparar canais'));
    fits('comparação');
    await tapOn(tester, find.byType(CloseButton));

    await tapOn(tester, find.byTooltip('Fechar'));
    fits('saída');
    await tapOn(tester, find.text('Guardar rascunho'));
    await tapOn(tester, find.byTooltip('Nova simulação'));
    fits('retomada');
    await tapOn(tester, find.text('Continuar o rascunho'));

    await tapOn(tester, find.text('Salvar'));
    fits('escolha da situação');
    await tapOn(tester, find.text('Salvar em análise'));
    fits('nome');
    await app.type(tester, 'Nome da peça', 'Suporte de fone');
    await tapOn(tester, find.text('Salvar').last);
    expect(world.simulations.created, hasLength(1));
    fits('detalhe');
  });
}
