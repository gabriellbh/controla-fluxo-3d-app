import 'package:controla_fluxo_3d/core/draft_store.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/draft_codec.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/draft_keeper.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/form/simulation_values.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart' show tapOn, fieldNamed;
import '../materials/materials_app.dart' as app show type;
import 'simulation_form_cubit_test.dart' show Seed, seed;
import 'simulation_result_test.dart' show fillExample;
import 'simulations_app.dart';

const _key = ('u1', DraftKind.simulation);
const _after = Duration(milliseconds: 900);

void main() {
  late SimulationWorld world;
  late Seed ids;

  setUp(() {
    world = SimulationWorld(SessionHarness());
    ids = seed(world);
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openSimulations(tester, world);
  }

  Future<void> open(WidgetTester tester) async {
    await start(tester);
    await tapOn(tester, find.byTooltip('Nova simulação'));
  }

  Future<void> close(WidgetTester tester) =>
      tapOn(tester, find.byTooltip('Fechar'));

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).controller!.text;

  test('RN-M008-06: o que se digita volta igual, inclusive inválido e '
      'ajuste vazio', () {
    const values = SimulationValues(
      name: 'A',
      pieces: '0',
      printTime: (hours: '', minutes: '99'),
      materials: [
        (savedLine: null, materialTypeId: 't', rollId: null, weight: '1,2,3'),
      ],
      averagePower: Adjustment(''),
      fixedFeeBasis: Adjustment(null),
    );
    final back = decodeDraft(
      encodeDraft((
        values: values,
        openSections: const {},
        savedAt: DateTime.utc(2026, 12, 29),
        summary: 's',
      )),
    )!;
    expect(back.values, values);
    expect(back.summary, 's');
  });

  test('RF-M008-14: versão desconhecida ou conteúdo estranho é descartado', () {
    expect(decodeDraft({'version': 2}), isNull);
    expect(decodeDraft({'version': draftVersion, 'values': 3}), isNull);
  });

  test('CA-M008-15: depois da saída da conta, nada é gravado', () async {
    final drafts = MemoryDrafts();
    String? account = 'u1';
    final keeper = DraftKeeper(store: drafts, account: () => account)
      ..changed(() => {}, dirty: true);
    account = null;
    await keeper.flush();
    expect(drafts.writes, 0);
    keeper.dispose();
  });

  testWidgets('RF-M008-14: grava 800 ms depois, só com alteração', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(_after);
    expect(world.drafts.writes, 0);

    await tester.enterText(fieldNamed('Peso usado'), '12');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(fieldNamed('Peso usado'), '120');
    await tester.pump(const Duration(milliseconds: 500));
    expect(world.drafts.writes, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(world.drafts.writes, 1);
    final stored = decodeDraft(world.drafts.data[_key]!)!;
    expect(stored.values.materials.single.weight, '120');
  });

  testWidgets('CA-M008-09: ao ir para segundo plano, grava na hora', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(fieldNamed('Peso usado'), '120');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(world.drafts.writes, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  testWidgets('RF-M008-14: guardar ao sair e continuar depois', (tester) async {
    await open(tester);
    await fillExample(tester);
    await tapOn(tester, find.text('Peça'));
    await app.type(tester, 'Nome da peça', 'Suporte de fone');
    await close(tester);

    expect(find.text('Guardar como rascunho?'), findsOneWidget);
    expect(find.textContaining('rascunho de Suporte de fone'), findsOneWidget);
    await tapOn(tester, find.text('Guardar rascunho'));
    expect(world.drafts.data, contains(_key));

    await tapOn(tester, find.byTooltip('Nova simulação'));
    expect(find.text('Você tem um rascunho'), findsOneWidget);
    expect(find.text('Suporte de fone'), findsOneWidget);
    expect(find.textContaining('Hoje, '), findsOneWidget);
    expect(find.textContaining('PLA, 120\u00a0g'), findsOneWidget);
    await tapOn(tester, find.text('Continuar o rascunho'));

    expect(find.text('R\$\u00a028,40'), findsOneWidget);
    // Como foi digitado, antes de o campo formatar.
    expect(textOf(tester, 'Peso usado'), '120');
  });

  testWidgets('RN-M008-05: começar do zero apaga o anterior', (tester) async {
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await close(tester);
    await tapOn(tester, find.text('Guardar rascunho'));

    await tapOn(tester, find.byTooltip('Nova simulação'));
    expect(find.text('Sem nome'), findsOneWidget);
    await tapOn(tester, find.text('Começar do zero'));
    expect(world.drafts.data, isEmpty);
    expect(textOf(tester, 'Peso usado'), '');
  });

  testWidgets('RF-M008-14: descartar apaga, e continuar editando fica', (
    tester,
  ) async {
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await tester.pump(_after);
    await close(tester);
    await tapOn(tester, find.text('Continuar editando'));
    expect(textOf(tester, 'Peso usado'), '120,00');

    await close(tester);
    await tapOn(tester, find.text('Descartar'));
    await tester.pump(_after);
    expect(world.drafts.data, isEmpty);
    expect(find.text('Guardar como rascunho?'), findsNothing);
  });

  testWidgets('RF-M008-14: falha ao guardar só aparece ao sair, e o '
      'formulário fica', (tester) async {
    world.drafts.failWrite = true;
    await open(tester);
    await app.type(tester, 'Peso usado', '120');
    await tester.pump(_after);
    expect(find.text('Não foi possível guardar o rascunho.'), findsNothing);

    await close(tester);
    await tapOn(tester, find.text('Guardar rascunho'));
    expect(find.text('Não foi possível guardar o rascunho.'), findsOneWidget);
    expect(textOf(tester, 'Peso usado'), '120,00');
  });

  testWidgets('CA-M008-15: salvar apaga, e a gravação atrasada não recria', (
    tester,
  ) async {
    await open(tester);
    await fillExample(tester);
    await tapOn(tester, find.text('Peça'));
    await app.type(tester, 'Nome da peça', 'Suporte');
    await tester.tap(find.text('Salvar aprovada'));
    await tester.pumpAndSettle();
    await tester.pump(_after);

    expect(world.simulations.created, hasLength(1));
    expect(world.drafts.data, isEmpty);
  });

  testWidgets('CA-M008-15: falha ao salvar mantém o rascunho', (tester) async {
    world.simulations.failWrite = .unavailable;
    await open(tester);
    await fillExample(tester);
    await tapOn(tester, find.text('Peça'));
    await app.type(tester, 'Nome da peça', 'Suporte');
    await tapOn(tester, find.text('Salvar aprovada'));

    expect(world.drafts.data, contains(_key));
  });

  testWidgets('RN-M008-06: item arquivado vira pendência ao retomar', (
    tester,
  ) async {
    await open(tester);
    await fillExample(tester);
    await close(tester);
    await tapOn(tester, find.text('Guardar rascunho'));
    world.channels.channels[ids.shopee] = (
      name: 'Shopee',
      input: world.channels.channels[ids.shopee]!.input,
      version: 2,
      isDefault: false,
      archived: true,
    );

    await tapOn(tester, find.byTooltip('Nova simulação'));
    await tapOn(tester, find.text('Continuar o rascunho'));
    expect(
      find.text('O canal escolhido não está mais disponível.'),
      findsNothing,
    );
    expect(find.text('Falta 1 dado'), findsOneWidget);
  });

  testWidgets('RF-M008-14: rascunho de versão desconhecida é ignorado', (
    tester,
  ) async {
    world.drafts.data[_key] = {'version': 99};
    await open(tester);
    expect(find.text('Você tem um rascunho'), findsNothing);
    expect(world.drafts.data, isEmpty);
    expect(find.text('Salvar aprovada'), findsOneWidget);
  });
}
