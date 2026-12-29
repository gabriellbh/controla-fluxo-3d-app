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

  group('busca, filtros e ordem', () {
    String add(
      String name, {
      SimulationStatus status = SimulationStatus.underReview,
      String createdAt = '2026-12-22T12:00:00+00:00',
      SimulationDraft? current,
      SimulationSources? from,
    }) => world.simulations.add(
      exampleSnapshot(name: name, status: status, current: current, from: from),
      createdAt: createdAt,
    );

    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(CfSearchField), text);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    Future<void> openFilters(WidgetTester tester) =>
        tapOn(tester, find.byType(CfFilterButton));

    testWidgets('RF-M009-02: busca por nome e limpa', (tester) async {
      add('Vaso');
      add('Chaveiro');
      await openSimulations(tester, world);

      await search(tester, 'vas');
      expect(find.text('Vaso'), findsOneWidget);
      expect(find.text('Chaveiro'), findsNothing);

      await search(tester, 'nada');
      expect(find.text('Nenhuma simulação com esses filtros'), findsOneWidget);
      await tapOn(tester, find.text('Limpar filtros'));
      expect(find.text('Chaveiro'), findsOneWidget);
    });

    testWidgets('CA-M009-05: combina situação, canal, impressora e material, '
        'e limpa', (tester) async {
      final channelId = world.channels.addBlank('Shopee');
      final from = sources(channels: [channel(id: channelId)]);
      add(
        'Aprovada no canal',
        from: from,
        status: SimulationStatus.approved,
        current: draft(channelId: channelId),
      );
      add(
        'Em análise no canal',
        current: draft(channelId: channelId),
        from: from,
      );
      add('Aprovada fora', status: SimulationStatus.approved);
      await openSimulations(tester, world);

      await openFilters(tester);
      await tapOn(tester, find.widgetWithText(CfChip, 'Aprovada'));
      await tapOn(tester, find.widgetWithText(CfChip, 'Shopee'));
      await tapOn(tester, find.text('Ver simulações'));

      expect(find.text('Filtros: 2'), findsOneWidget);
      expect(find.text('Aprovada no canal'), findsOneWidget);
      expect(find.text('Em análise no canal'), findsNothing);
      expect(find.text('Aprovada fora'), findsNothing);
      expect(world.simulations.queries.last.filters.channel!.id, channelId);

      await openFilters(tester);
      await tapOn(tester, find.text('Limpar'));
      expect(find.text('Filtros'), findsOneWidget);
      expect(find.text('Aprovada fora'), findsOneWidget);
    });

    testWidgets('RN-009-24: os arquivados aparecem nas opções', (tester) async {
      final id = world.channels.addBlank('Feira');
      final saved = world.channels.channels[id]!;
      world.channels.channels[id] = (
        name: saved.name,
        input: saved.input,
        archived: true,
        isDefault: saved.isDefault,
        version: saved.version,
      );
      await openSimulations(tester, world);
      await openFilters(tester);

      expect(find.text('Feira (arquivado)'), findsOneWidget);
    });

    testWidgets('RN-009-24: falha nas opções desativa só o grupo', (
      tester,
    ) async {
      world.channels.failRead = AppErrorCode.unavailable;
      await openSimulations(tester, world);
      await openFilters(tester);

      expect(find.text('Não foi possível carregar as opções.'), findsOneWidget);
      expect(find.widgetWithText(CfChip, 'Aprovada'), findsOneWidget);
    });

    testWidgets('RN-009-23: período invertido não é consultado', (
      tester,
    ) async {
      await openSimulations(tester, world);
      final before = world.simulations.queries.length;
      await openFilters(tester);

      // O primeiro "Escolher" é sempre o próximo campo vazio.
      for (final day in ['20', '10']) {
        await tapOn(tester, find.text('Escolher').first);
        await tester.tap(find.text(day).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      expect(
        find.text('A data inicial deve ser até a data final.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<CfButton>(find.widgetWithText(CfButton, 'Ver simulações'))
            .onPressed,
        isNull,
      );
      expect(world.simulations.queries, hasLength(before));
    });

    testWidgets('RF-M009-02: a ordem muda e não conta como filtro', (
      tester,
    ) async {
      add('Zebra', createdAt: '2026-12-23T12:00:00+00:00');
      add('Abelha');
      await openSimulations(tester, world);
      expect(
        tester.getTopLeft(find.text('Zebra')).dy,
        lessThan(tester.getTopLeft(find.text('Abelha')).dy),
      );

      await tapOn(tester, find.text('Mais recentes'));
      await tapOn(tester, find.text('Nome'));

      expect(find.text('Filtros'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Abelha')).dy,
        lessThan(tester.getTopLeft(find.text('Zebra')).dy),
      );
      expect(world.simulations.queries.last.filters.sort, SimulationSort.name);
    });
  });
}
