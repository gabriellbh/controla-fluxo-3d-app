import 'package:controla_fluxo_3d/core/draft_store.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' hide type;
import 'simulations_app.dart';
import 'simulations_fakes.dart';

void main() {
  late SimulationWorld world;

  setUp(() => world = SimulationWorld(SessionHarness()));

  Future<GoRouter> copy(WidgetTester tester, String id) async {
    final router = await openSimulations(tester, world);
    router.push('/simulations/new?from=$id').ignore();
    await tester.pumpAndSettle();
    return router;
  }

  String save() =>
      world.simulations.add(exampleSnapshot(status: SimulationStatus.approved));

  testWidgets('CA-M009-16: abre com o nome da cópia e sai sem perguntar', (
    tester,
  ) async {
    final id = save();
    world.drafts.data[('u1', DraftKind.simulation)] = {'qualquer': 1};
    await copy(tester, id);
    await tapOn(tester, find.text('Peça'));

    expect(find.text('Suporte de fone (cópia)'), findsWidgets);
    expect(find.text('R\$\u00a028,40'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Fechar'));
    expect(find.text('Sair sem salvar?'), findsNothing);
    expect(world.drafts.data, hasLength(1));
    expect(world.drafts.writes, 0);
  });

  for (final (button, status) in [
    ('Salvar em análise', SimulationStatus.underReview),
    ('Salvar aprovada', SimulationStatus.approved),
  ]) {
    testWidgets('CA-M009-12: "$button" cria outra e mantém o resultado', (
      tester,
    ) async {
      final id = save();
      final original = world.simulations.records[id]!;
      world.drafts.data[('u1', DraftKind.simulation)] = {'qualquer': 1};
      await copy(tester, id);
      await tapOn(tester, find.text(button));

      expect(world.simulations.records, hasLength(2));
      expect(world.simulations.records[id], same(original));
      final created = world.simulations.created.single;
      expect(created.details.name, 'Suporte de fone (cópia)');
      expect(created.details.status, status);
      expect(created.costing.cost, original.snapshot.costing.cost);
      expect(created.costing.quote, original.snapshot.costing.quote);
      expect(world.drafts.data, hasLength(1));
    });
  }

  testWidgets('RF-M009-05: original que não existe mais', (tester) async {
    await copy(tester, '00000000-0000-4000-8000-000000000999');
    expect(find.text('Esta simulação não existe mais'), findsOneWidget);
  });

  testWidgets('RF-M009-05: endereço inválido não é consultado', (tester) async {
    await copy(tester, 'abc');
    expect(find.text('Esta simulação não existe mais'), findsOneWidget);
    await tapOn(tester, find.text('Ver as simulações'));
    expect(find.text('Nenhuma simulação ainda'), findsOneWidget);
  });
}
