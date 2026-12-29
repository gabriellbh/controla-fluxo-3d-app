import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import 'simulation_fixtures.dart';
import 'simulations_app.dart';
import 'simulations_fakes.dart';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  testWidgets('RF-M008-16: a barra abre em Simulações, com Mais ao lado', (
    tester,
  ) async {
    await openSimulations(tester, world);
    expect(
      tester.widget<CfNavBar>(find.byType(CfNavBar)).items.map((i) => i.label),
      ['Simulações', 'Mais'],
    );
    expect(find.text('Nenhuma simulação ainda'), findsOneWidget);
  });

  testWidgets('RF-M008-16: nome, data, canal, peças, custo, margem, preço e '
      'situação, das mais recentes para as mais antigas', (tester) async {
    world.simulations
      ..add(
        exampleSnapshot(status: SimulationStatus.approved),
        createdAt: '2026-12-22T12:00:00+00:00',
      )
      ..add(
        exampleSnapshot(
          name: 'Vaso',
          current: draft(pieces: 1, priceMode: PriceMode.markup, markup: '100'),
        ),
        createdAt: '2026-12-23T12:00:00+00:00',
      );
    await openSimulations(tester, world);

    expect(find.text('Suporte de fone'), findsOneWidget);
    expect(find.text('R\$\u00a028,40'), findsOneWidget);
    expect(find.text('22/12/2026 · Shopee · 4 peças'), findsOneWidget);
    expect(find.text('23/12/2026 · Shopee · 1 peça'), findsOneWidget);
    expect(find.text('Custo R\$\u00a010,20 · margem 29,99%'), findsOneWidget);
    expect(find.text('Aprovada'), findsOneWidget);
    expect(find.text('Em análise'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Vaso')).dy,
      lessThan(tester.getTopLeft(find.text('Suporte de fone')).dy),
    );
  });

  testWidgets('RF-M008-16: erro com nova tentativa', (tester) async {
    world.simulations.failRead = AppErrorCode.unavailable;
    await openSimulations(tester, world);
    expect(
      find.text('Não foi possível carregar as simulações'),
      findsOneWidget,
    );

    world.simulations.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Nenhuma simulação ainda'), findsOneWidget);
  });

  testWidgets('CA-M008-08: a lista cabe em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    world.simulations.add(exampleSnapshot());
    await openSimulations(tester, world);
    expect(tester.takeException(), isNull);
  });
}
