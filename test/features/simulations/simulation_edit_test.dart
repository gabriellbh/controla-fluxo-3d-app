import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_values.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' as app show type;
import '../materials/materials_app.dart' hide type;
import 'simulation_fixtures.dart';
import 'simulations_app.dart';
import 'simulations_fakes.dart';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  /// Uma simulação salva, cujos cadastros não existem neste mundo.
  String save({String name = 'Suporte de fone', SimulationSnapshot? value}) =>
      world.simulations.add(value ?? exampleSnapshot(name: name));

  Future<GoRouter> edit(WidgetTester tester, String id) async {
    final router = await openSimulations(tester, world);
    router.go('/simulations/$id/edit');
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> submit(WidgetTester tester) =>
      tapOn(tester, find.text('Salvar alterações'));

  CostingSnapshot saved(String id) =>
      world.simulations.records[id]!.snapshot.costing;

  testWidgets('CA-M009-07: mudar só o nome mantém o custo e o preço salvos, '
      'mesmo sem os cadastros', (tester) async {
    final id = save();
    final before = saved(id);
    await edit(tester, id);
    expect(find.text('Editar simulação'), findsOneWidget);
    expect(find.text('R\$\u00a028,40'), findsOneWidget);

    await tapOn(tester, find.text('Peça'));
    await app.type(tester, 'Nome da peça', 'Suporte novo');
    await submit(tester);

    expect(
      world.simulations.records[id]!.snapshot.details.name,
      'Suporte novo',
    );
    expect(world.simulations.records[id]!.info.version, 2);
    expect(saved(id).cost, before.cost);
    expect(saved(id).quote, before.quote);
    expect(find.text('Alterações salvas.'), findsOneWidget);
  });

  testWidgets('CA-M009-07: mudar o peso recalcula com os valores salvos', (
    tester,
  ) async {
    final id = save();
    final before = saved(id);
    await edit(tester, id);

    await app.type(tester, 'Peso usado', '240');
    await submit(tester);

    expect(saved(id).totalWeight, d('240'));
    expect(
      saved(id).materials.single.costPerKg,
      before.materials.single.costPerKg,
    );
    expect(saved(id).energyTariff, before.energyTariff);
    expect(saved(id).cost.unitCost, isNot(before.cost.unitCost));
  });

  testWidgets('CA-M009-10: os itens que sumiram continuam, marcados', (
    tester,
  ) async {
    // Os ids da simulação não existem nos cadastros deste mundo.
    final id = save();
    await edit(tester, id);

    await tapOn(tester, find.text('Canal'));
    await tapOn(tester, find.widgetWithText(CfSelectField, 'Shopee'));
    expect(find.text('Shopee (arquivado)'), findsOneWidget);
  });

  test('RN-009-03: trocar de canal e voltar traz os ajustes salvos', () {
    final opened = SimulationValues.fromSaved(
      world.simulations.records[save(
        value: exampleSnapshot(current: draft(commission: adjusted('11'))),
      )]!,
    );
    final other = opened.withChannel('outro');
    expect(other.commission, isNull);
    expect(other, isNot(opened));
    expect(other.withChannel(opened.channelId), opened);
  });

  testWidgets('CA-M009-10: o rolo que sumiu continua na linha, marcado', (
    tester,
  ) async {
    // O tipo existe; o rolo, não.
    final pla = world.materials.addType('PLA', '110.00');
    final id = save(
      value: exampleSnapshot(
        current: draft(
          materials: [row(materialTypeId: pla, rollId: 'r1')],
        ),
        from: sources(
          materialTypes: [type(id: pla)],
          rolls: [roll(materialTypeId: pla)],
        ),
      ),
    );
    await edit(tester, id);

    expect(find.text('PLA · Voolt · Preto (arquivado)'), findsOneWidget);
    await tapOn(tester, find.text('PLA · Voolt · Preto (arquivado)'));
    // Só a linha que o salvou o oferece.
    expect(find.text('Valor salvo nesta simulação'), findsOneWidget);
  });

  testWidgets('RF-M009-05: a situação é mantida', (tester) async {
    final id = save(value: exampleSnapshot(status: SimulationStatus.approved));
    await edit(tester, id);
    await submit(tester);

    expect(
      world.simulations.records[id]!.snapshot.details.status,
      SimulationStatus.approved,
    );
  });

  testWidgets('CA-M009-13: no conflito, recarregar traz o que está salvo', (
    tester,
  ) async {
    final id = save();
    await edit(tester, id);
    await app.type(tester, 'Peso usado', '240');
    await world.simulations.setStatus(
      world.simulations.records[id]!.info.target,
      SimulationStatus.approved,
    );
    await submit(tester);
    await tapOn(tester, find.text('Recarregar'));

    expect(find.text('120,00'), findsOneWidget);
    await submit(tester);
    expect(world.simulations.records[id]!.info.version, 3);
  });

  testWidgets('CA-M009-13: excluída leva à lista', (tester) async {
    final id = save();
    await edit(tester, id);
    await world.simulations.remove(id);
    await submit(tester);

    expect(find.text('Este registro foi excluído.'), findsOneWidget);
    expect(find.text('Nenhuma simulação ainda'), findsOneWidget);
  });

  testWidgets('RN-M009-02: sair com alteração só pergunta se descarta', (
    tester,
  ) async {
    final id = save();
    await edit(tester, id);
    await app.type(tester, 'Peso usado', '240');
    await tester.pump(const Duration(seconds: 1));
    await tapOn(tester, find.byTooltip('Fechar'));

    expect(find.text('Guardar rascunho'), findsNothing);
    await tapOn(tester, find.text('Descartar e sair'));
    expect(world.drafts.writes, 0);
    expect(world.simulations.writes, 0);
  });

  testWidgets('RN-M009-01: regras mais novas bloqueiam pelo endereço', (
    tester,
  ) async {
    final example = exampleSnapshot();
    final id = save(
      value: SimulationSnapshot(
        details: example.details,
        costing: newerRules(example.costing),
      ),
    );
    await edit(tester, id);

    expect(find.text('Atualize o aplicativo para editar'), findsOneWidget);
    expect(find.text('Salvar alterações'), findsNothing);
    await tapOn(tester, find.text('Ver a simulação'));
    await tapOn(tester, find.text('Testar um preço'));
    expect(
      find.text('Atualize o aplicativo para testar um preço'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M009-05: endereço de simulação que não existe', (
    tester,
  ) async {
    final router = await openSimulations(tester, world);
    router.go('/simulations/abc/edit');
    await tester.pumpAndSettle();
    expect(find.text('Esta simulação não existe mais'), findsOneWidget);
  });
}
