import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:flutter/material.dart' show CloseButton, Size, Text;
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_app.dart' show tapOn;
import '../materials/materials_app.dart' as app show type;
import 'simulation_fixtures.dart';
import 'simulation_form_cubit_test.dart' show Seed, loader, seed;
import 'simulations_app.dart';
import 'simulations_fakes.dart';

const _changed = 'Os cadastros mudaram depois desta simulação.';
const _changedForm = 'Os cadastros mudaram desde que esta simulação foi salva.';

void main() {
  late SimulationWorld world;
  late Seed ids;

  setUp(() {
    world = SimulationWorld(SessionHarness());
    ids = seed(world);
  });

  /// Salva o exemplo sobre os cadastros como estão agora.
  Future<String> save() async => world.simulations.add(
    exampleSnapshot(
      current: draft(
        printerId: ids.printer,
        channelId: ids.shopee,
        materials: [row(materialTypeId: ids.pla)],
      ),
      from: await loader(world)(),
    ),
  );

  void raiseTariff([String value = '1.050000']) => world.settings.energy = (
    tariff: Decimal(value),
    updatedOn: '2026-12-29',
    notes: null,
  );

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSimulations(tester, world);
    await tapOn(tester, find.text('Suporte de fone'));
  }

  Decimal? tariffOf(String id) =>
      world.simulations.records[id]!.snapshot.costing.energyTariff;

  testWidgets('RF-M009-06: sem mudança, não há aviso nem item no menu', (
    tester,
  ) async {
    await save();
    await open(tester);
    expect(find.textContaining(_changed), findsNothing);
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    expect(find.text('Atualizar parâmetros'), findsNothing);
  });

  testWidgets('CA-M009-11: o detalhe avisa, mostra antes e depois e só grava '
      'ao salvar', (tester) async {
    final id = await save();
    raiseTariff();
    await open(tester);
    expect(find.textContaining(_changed), findsOneWidget);

    await tapOn(tester, find.text('Ver o que mudou'));
    expect(
      find.bySemanticsLabel(
        'Tarifa de energia: de R\$\u00a00,95/kWh para R\$\u00a01,05/kWh',
      ),
      findsOneWidget,
    );
    expect(find.text('Efeito nesta simulação'), findsOneWidget);
    await tapOn(tester, find.text('Aplicar'));

    expect(
      find.text('Parâmetros atualizados. Salve para gravar.'),
      findsOneWidget,
    );
    expect(find.textContaining(_changedForm), findsNothing);
    expect(world.simulations.writes, 0);
    await tapOn(tester, find.text('Salvar alterações'));
    expect(tariffOf(id), Decimal('1.050000'));
  });

  for (final (name, cancel) in [
    ('Cancelar', find.text('Cancelar')),
    ('fechar', find.byType(CloseButton)),
  ]) {
    testWidgets('CA-M009-04: pelo detalhe, $name volta sem gravar', (
      tester,
    ) async {
      final id = await save();
      raiseTariff();
      await open(tester);
      await tapOn(tester, find.byTooltip('Ações da simulação'));
      await tapOn(tester, find.text('Atualizar parâmetros'));
      await tapOn(tester, cancel);

      expect(find.byTooltip('Ações da simulação'), findsOneWidget);
      expect(world.simulations.writes, 0);
      expect(tariffOf(id), Decimal('0.950000'));
    });
  }

  testWidgets('CA-M009-04: na edição, cancelar não muda o formulário e sair '
      'depois de aplicar não grava', (tester) async {
    await save();
    raiseTariff();
    await open(tester);
    await tapOn(tester, find.text('Editar'));
    expect(find.textContaining(_changedForm), findsOneWidget);

    await tapOn(tester, find.text('Atualizar parâmetros'));
    await tapOn(tester, find.text('Cancelar'));
    await tapOn(tester, find.byTooltip('Fechar'));
    expect(find.text('Sair sem salvar?'), findsNothing);

    await tapOn(tester, find.text('Editar'));
    await tapOn(tester, find.text('Atualizar parâmetros'));
    await tapOn(tester, find.text('Aplicar'));
    await tapOn(tester, find.byTooltip('Fechar'));
    await tapOn(tester, find.text('Descartar e sair'));
    expect(world.simulations.writes, 0);
  });

  testWidgets('RF-M009-06: a cópia também avisa', (tester) async {
    await save();
    raiseTariff();
    await open(tester);
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    await tapOn(tester, find.text('Duplicar'));
    expect(find.textContaining(_changedForm), findsOneWidget);
  });

  testWidgets('CA-M009-10: item arquivado pede substituto antes de aplicar', (
    tester,
  ) async {
    final id = await save();
    final other = world.channels.add(channelInput('Feira'));
    world.channels.channels.remove(ids.shopee);
    await open(tester);
    expect(
      find.textContaining('O canal Shopee foi arquivado.'),
      findsOneWidget,
    );

    await tapOn(tester, find.text('Ver o que mudou'));
    expect(find.text('Escolha um substituto para continuar.'), findsOneWidget);
    expect(
      tester
          .widget<CfButton>(find.widgetWithText(CfButton, 'Aplicar'))
          .onPressed,
      isNull,
    );
    await tapOn(
      tester,
      find.widgetWithText(CfSelectField, 'Canal no lugar do arquivado'),
    );
    await tapOn(tester, find.text('Feira'));
    await tapOn(tester, find.text('Aplicar'));
    await tapOn(tester, find.text('Salvar alterações'));

    expect(world.simulations.records[id]!.snapshot.costing.channelId, other);
  });

  testWidgets('RF-M009-06: com pendência no formulário, mostra as mudanças '
      'sem o efeito', (tester) async {
    await save();
    raiseTariff();
    await open(tester);
    await tapOn(tester, find.text('Editar'));
    await app.type(tester, 'Peso usado', '');
    await tapOn(tester, find.text('Atualizar parâmetros'));

    expect(
      find.text('Corrija as pendências para ver o efeito.'),
      findsOneWidget,
    );
    expect(find.text('O que mudou nos cadastros'), findsOneWidget);
  });

  testWidgets('CA-M009-11: cadastros que mudam com a tela aberta refazem os '
      'valores', (tester) async {
    await save();
    raiseTariff();
    await open(tester);
    await tapOn(tester, find.text('Ver o que mudou'));
    raiseTariff('2.000000');
    world.materials.changes.publish('settings', '');
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(
        'Tarifa de energia: de R\$\u00a00,95/kWh para R\$\u00a02,00/kWh',
      ),
      findsOneWidget,
    );
  });

  testWidgets('RN-M009-03: sem os cadastros, o detalhe abre sem o aviso', (
    tester,
  ) async {
    await save();
    raiseTariff();
    world.settings.failRead = AppErrorCode.unavailable;
    await open(tester);

    expect(find.text('Editar'), findsOneWidget);
    expect(find.textContaining(_changed), findsNothing);
    await tapOn(tester, find.byTooltip('Ações da simulação'));
    expect(find.text('Atualizar parâmetros'), findsNothing);
  });

  testWidgets('RF-M009-09: comparar canais no detalhe mostra o salvo e abre a '
      'edição com o escolhido', (tester) async {
    final id = await save();
    final saved = world.simulations.records[id]!.snapshot.costing;
    raiseTariff();
    await open(tester);
    await tapOn(tester, find.text('Comparar canais'));

    // O canal salvo mostra o resultado salvo, mesmo com a tarifa nova.
    expect(find.text('R\$\u00a028,40'), findsOneWidget);
    final shown = [
      for (final element in find.byType(Text).evaluate())
        (element.widget as Text).data,
    ];
    await tapOn(tester, find.text('Mercado Livre'));

    expect(find.text('Editar simulação'), findsOneWidget);
    expect(world.simulations.writes, 0);
    await tapOn(tester, find.text('Salvar alterações'));
    final updated = world.simulations.records[id]!.snapshot.costing;
    expect(updated.channelId, ids.other);
    expect(updated.energyTariff, saved.energyTariff);
    // O preço gravado é o que a linha mostrava.
    expect(shown, contains(formatMoney(updated.quote.suggested.price)));
  });
}
