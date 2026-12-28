import 'package:bloc_test/bloc_test.dart';
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/features/materials/presentation/rolls/roll_detail_cubit.dart';
import 'package:controla_fluxo_3d/features/materials/presentation/rolls/roll_detail_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/forms/record_detail_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import 'materials_app.dart';
import 'materials_fakes.dart';

const _nbsp = '\u00a0';

void main() {
  late SessionHarness h;
  late FakeMaterials db;
  late String pla;
  late String id;

  setUp(() {
    h = SessionHarness();
    db = FakeMaterials();
    pla = db.addType('PLA', '120.000000');
    id = db.addRoll(
      pla,
      brand: 'Nortefil',
      color: 'Preto',
      shipping: '10.00',
      date: '2026-12-05',
    );
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openMaterials(tester, h, db);
    await tapOn(tester, find.text('PLA Preto'));
  }

  Future<void> menu(WidgetTester tester, String action) async {
    await tapOn(tester, find.byTooltip('Ações do rolo'));
    await tapOn(tester, find.text(action));
  }

  Future<void> button(WidgetTester tester, String label) =>
      tapOn(tester, find.widgetWithText(CfButton, label));

  testWidgets('RF-M005-05: valor principal, dados e autoria', (tester) async {
    await open(tester);

    expect(find.text('R\$${_nbsp}0,1100'), findsOneWidget);
    expect(find.text('R\$${_nbsp}110,00/kg'), findsOneWidget);
    for (final text in ['Nortefil', '1.000${_nbsp}g', '05/12/2026']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Cadastrado por Ana em 05/12/2026'), findsOneWidget);
    expect(find.widgetWithText(CfButton, 'Editar'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Ações do rolo'));
    for (final action in ['Duplicar', 'Arquivar', 'Excluir']) {
      expect(find.text(action), findsOneWidget);
    }
  });

  testWidgets('CA-M005-06: duplicar pelo menu', (tester) async {
    await open(tester);
    await menu(tester, 'Duplicar');
    expect(find.text('Salvar rolo'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Nortefil'), findsOneWidget);
  });

  testWidgets('RF-M005-05: arquivar pede confirmação, e reativar não', (
    tester,
  ) async {
    await open(tester);
    await menu(tester, 'Arquivar');
    expect(find.text('Arquivar PLA · Nortefil · Preto?'), findsOneWidget);
    expect(
      find.text('Ele deixa de aparecer em novas simulações.'),
      findsOneWidget,
    );
    await button(tester, 'Arquivar rolo');
    expect(db.rolls[id]!.archived, isTrue);
    expect(find.text('Arquivado'), findsOneWidget);

    await menu(tester, 'Reativar');
    expect(db.rolls[id]!.archived, isFalse);
  });

  testWidgets('RF-M005-05: exclui e volta à lista', (tester) async {
    await open(tester);
    await menu(tester, 'Excluir');
    expect(find.text('O rolo não pode ser recuperado.'), findsOneWidget);
    await button(tester, 'Excluir rolo');

    expect(find.byType(RollDetailPage), findsNothing);
    expect(find.text('Rolo excluído.'), findsOneWidget);
    expect(db.rolls, isEmpty);
  });

  testWidgets('CA-M005-05: rolo em uso oferece arquivar', (tester) async {
    db.inUse.add(id);
    await open(tester);
    await menu(tester, 'Excluir');
    await button(tester, 'Excluir rolo');

    expect(
      find.text('PLA · Nortefil · Preto não pode ser excluído'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e o '
        'histórico continua.',
      ),
      findsOneWidget,
    );
    await button(tester, 'Arquivar rolo');
    expect(db.rolls[id]!.archived, isTrue);

    // Já arquivado, só resta voltar. O aviso breve sai antes.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await menu(tester, 'Excluir');
    await button(tester, 'Excluir rolo');
    expect(find.widgetWithText(CfButton, 'Arquivar rolo'), findsNothing);
    await button(tester, 'Voltar');
    expect(db.rolls, hasLength(1));
  });

  testWidgets('RF-M005-07: mostra o atual e o novo antes de mudar o padrão', (
    tester,
  ) async {
    await open(tester);
    await button(tester, 'Usar como padrão');
    expect(find.text('Mudar o custo padrão de PLA?'), findsOneWidget);
    expect(
      find.text('R\$${_nbsp}120,00/kg → R\$${_nbsp}110,00/kg'),
      findsOneWidget,
    );
    expect(
      find.text('Vale para novas simulações. As salvas não mudam.'),
      findsOneWidget,
    );
    await button(tester, 'Usar R\$${_nbsp}110,00/kg');

    expect(db.types[pla]!.cost, Decimal('110'));
    expect(find.text('Este já é o custo padrão de PLA.'), findsOneWidget);
    expect(find.widgetWithText(CfButton, 'Usar como padrão'), findsNothing);
  });

  testWidgets('RF-M005-07: tipo sem custo padrão', (tester) async {
    db.types[pla] = (name: 'PLA', cost: null, version: 1, costAt: null);
    await open(tester);
    await button(tester, 'Usar como padrão');
    expect(find.text('Não informado → R\$${_nbsp}110,00/kg'), findsOneWidget);
  });

  testWidgets('RF-M005-07: com conflito, confirma de novo com o valor atual', (
    tester,
  ) async {
    await open(tester);
    await button(tester, 'Usar como padrão');
    db.types[pla] = (
      name: 'PLA',
      cost: Decimal('99.000000'),
      version: 2,
      costAt: null,
    );
    await button(tester, 'Usar R\$${_nbsp}110,00/kg');

    expect(
      find.text('R\$${_nbsp}99,00/kg → R\$${_nbsp}110,00/kg'),
      findsOneWidget,
    );
    await button(tester, 'Usar R\$${_nbsp}110,00/kg');
    expect(db.types[pla]!.cost, Decimal('110'));
  });

  testWidgets('CA-M003-04: falha na ação fica na tela', (tester) async {
    await open(tester);
    db.failWrite = AppErrorCode.unavailable;
    await menu(tester, 'Arquivar');
    await button(tester, 'Arquivar rolo');

    expect(find.text(AppErrorCode.unavailable.message), findsOneWidget);
    expect(find.text('Rolo arquivado.'), findsNothing);
  });

  testWidgets('CA-M003-07: detalhe e diálogos em 360 px a 200%', (
    tester,
  ) async {
    smallScreen(tester);
    await openMaterials(tester, h, db);
    await tapOn(tester, find.text('PLA Preto'));
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.byTooltip('Ações do rolo'));
    expect(tester.takeException(), isNull);
  });

  blocTest<RollDetailCubit, RecordDetailState<Roll>>(
    'RN-M003-03: uma ação por vez',
    build: () => RollDetailCubit(
      id: id,
      rolls: db.rollRepository,
      types: db.typeRepository,
      changes: db.changes,
    ),
    act: (cubit) async {
      await cubit.refresh();
      final roll = cubit.state.record!;
      final results = await Future.wait([
        cubit.archive(roll),
        cubit.archive(roll),
      ]);
      expect(results, [(error: null), null]);
    },
    verify: (_) => expect(db.writes, 1),
  );
}
