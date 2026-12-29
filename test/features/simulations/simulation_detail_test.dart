import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show smallScreen, tapOn;
import 'simulation_fixtures.dart';
import 'simulations_app.dart';
import 'simulations_fakes.dart';

String money(String value) => 'R\$\u00a0$value';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  Future<void> open(WidgetTester tester, SimulationSnapshot snapshot) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    world.simulations.add(snapshot);
    await openSimulations(tester, world);
    await tapOn(tester, find.text(snapshot.details.name));
  }

  Finder pair(String label, String value) => find.byWidgetPredicate(
    (widget) =>
        widget is CfKeyValue && widget.label == label && widget.value == value,
  );

  Finder marked(String label) => find.byWidgetPredicate(
    (widget) =>
        widget is CfKeyValue && widget.label == label && widget.badge != null,
  );

  testWidgets('RF-M008-17: resultado, composição, dados e autoria', (
    tester,
  ) async {
    await open(
      tester,
      exampleSnapshot(description: 'Para a mesa', notes: 'Conferir o tempo'),
    );

    expect(find.text('22/12/2026 · Shopee · 4 peças'), findsOneWidget);
    expect(find.text('Em análise'), findsOneWidget);
    expect(find.text('Preço sugerido'), findsOneWidget);
    expect(find.text(money('28,40')), findsNWidgets(2));
    expect(find.text(money('17,76')), findsOneWidget);
    expect(pair('Taxas do canal', money('9,68')), findsOneWidget);
    expect(pair('Lucro por peça', money('8,52')), findsOneWidget);
    expect(pair('Lucro do lote', money('34,07')), findsOneWidget);
    expect(pair('Margem líquida', '29,99%'), findsOneWidget);
    expect(pair('Custo do lote', money('40,81')), findsOneWidget);
    expect(find.text('Filamento'), findsOneWidget);
    expect(find.textContaining('32,35%'), findsOneWidget);
    expect(pair('Impressora', 'A1 Mini'), findsOneWidget);
    expect(
      pair('PLA · 120\u00a0g · ${money('110,00')}/kg', money('13,20')),
      findsOneWidget,
    );
    expect(pair('Tarifa', '${money('0,95')}/kWh'), findsOneWidget);
    expect(pair('Depreciação por hora', '${money('0,40')}/h'), findsOneWidget);
    expect(
      pair('Manutenção por hora', '${money('0,20')}/h (geral)'),
      findsOneWidget,
    );
    expect(find.text('Conferir o tempo'), findsOneWidget);
    expect(find.text('Para a mesa'), findsOneWidget);
    expect(find.text('Criada por Ana em 22/12/2026'), findsOneWidget);
    expect(marked('Potência média'), findsNothing);
  });

  testWidgets('RF-M008-17: os valores ajustados aparecem marcados', (
    tester,
  ) async {
    await open(
      tester,
      exampleSnapshot(
        current: draft(
          averagePower: adjusted('90'),
          failureRate: adjusted('8'),
          packaging: adjusted('2'),
          commission: adjusted('12'),
          tax: adjusted('5'),
          fixedFee: adjusted('3'),
          fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
          unitsPerOrder: 2,
          margin: adjusted('25'),
        ),
      ),
    );
    for (final label in [
      'Potência média',
      'Reserva para falhas',
      'Embalagem por peça',
      'Comissão',
      'Imposto',
      'Taxa fixa',
      'Forma da taxa fixa',
      'Margem',
    ]) {
      expect(marked(label), findsOneWidget, reason: label);
    }
    expect(marked('Tarifa'), findsNothing);
    expect(pair('Unidades por pedido', '2'), findsOneWidget);
  });

  testWidgets('RN-M008-02: margem e participação não aplicáveis ficam sem '
      'valor, nunca zero', (tester) async {
    await open(
      tester,
      exampleSnapshot(
        current: draft(
          preparationMinutes: 0,
          finishingMinutes: 0,
          assemblyMinutes: 0,
          packaging: adjusted('0'),
          failureRate: adjusted('0'),
          extraCosts: d('0'),
          commission: adjusted('0'),
          tax: adjusted('0'),
          fixedFee: adjusted('0'),
          priceMode: PriceMode.markup,
          markup: '0',
        ),
        from: sources(
          printers: [printer(purchasePrice: '0')],
          materialTypes: [type(defaultCostPerKg: '0')],
          parameters: settings(tariff: '0', maintenance: '0'),
        ),
      ),
    );
    expect(pair('Margem líquida', '—'), findsOneWidget);
    expect(pair('Markup', '0,00%'), findsOneWidget);
    expect(find.textContaining('%'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M008-13: aprovar não pede confirmação', (tester) async {
    await open(tester, exampleSnapshot());
    await tapOn(tester, find.text('Aprovar'));

    expect(find.text('Simulação aprovada.'), findsOneWidget);
    expect(find.text('Aprovada'), findsOneWidget);
    expect(find.text('Aprovar'), findsNothing);
    expect(
      find.textContaining('Atualizada por Bia em 29/12/2026'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M008-13: conflito ao aprovar avisa e relê', (tester) async {
    await open(tester, exampleSnapshot());
    world.simulations.failWrite = AppErrorCode.conflict;
    await tapOn(tester, find.text('Aprovar'));

    expect(find.textContaining('Outra pessoa alterou'), findsOneWidget);
    expect(find.text('Aprovar'), findsOneWidget);
  });

  testWidgets('RF-M008-13: aprovar uma excluída volta à lista', (tester) async {
    await open(tester, exampleSnapshot());
    world.simulations.records.clear();
    await tapOn(tester, find.text('Aprovar'));

    expect(find.text('Este registro foi excluído.'), findsOneWidget);
    // De volta à lista, sem o detalhe.
    expect(find.text('Preço sugerido'), findsNothing);
    expect(find.text('Simulações'), findsWidgets);
  });

  testWidgets('RF-M008-17: registro inexistente tem tela própria', (
    tester,
  ) async {
    final router = await openSimulations(tester, world);
    router.go('/simulations/00000000-0000-4000-8000-000000000999');
    await tester.pumpAndSettle();
    expect(find.text('Esta simulação não existe mais'), findsOneWidget);
  });

  testWidgets('CA-M008-08: o detalhe cabe em 360 px com fonte em 200%', (
    tester,
  ) async {
    smallScreen(tester);
    world.simulations.add(exampleSnapshot(notes: 'Conferir'));
    await openSimulations(tester, world);
    await tapOn(tester, find.text('Suporte de fone'));
    await tester.drag(find.byType(ListView).last, const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
