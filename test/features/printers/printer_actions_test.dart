import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/printers/presentation/detail/printer_detail_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import 'printers_app.dart';
import 'printers_fakes.dart';

const _noDefault = 'O sistema fica sem impressora padrão.';

void main() {
  late SessionHarness h;
  late FakePrinters db;

  setUp(() {
    h = SessionHarness();
    db = FakePrinters(FakeMaterials());
  });

  Future<void> open(WidgetTester tester, [String name = 'Bancada']) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openPrinters(tester, h, db);
    await tapOn(tester, find.text(name));
  }

  Future<void> menu(WidgetTester tester, String action) async {
    // O aviso breve cobre o fim da folha.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapOn(tester, find.byTooltip('Ações da impressora'));
    await tapOn(tester, find.text(action));
  }

  Future<void> button(WidgetTester tester, String label) =>
      tapOn(tester, find.widgetWithText(CfButton, label));

  testWidgets('CA-M004-06: definir como padrão troca a única', (tester) async {
    final old = db.add(printerInput('Antiga'), isDefault: true);
    final id = db.add(printerInput('Bancada'));
    await open(tester);
    await menu(tester, 'Definir como padrão');

    expect(db.printers[id]!.isDefault, isTrue);
    expect(db.printers[old]!.isDefault, isFalse);
    expect(find.text('Padrão'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapOn(tester, find.byTooltip('Ações da impressora'));
    expect(find.text('Definir como padrão'), findsNothing);
  });

  testWidgets('CA-M004-06: arquivar a padrão avisa e deixa nenhuma', (
    tester,
  ) async {
    final id = db.add(printerInput('Bancada'), isDefault: true);
    await open(tester);
    await menu(tester, 'Arquivar');
    expect(find.text('Arquivar Bancada?'), findsOneWidget);
    expect(
      find.textContaining('Ela deixa de aparecer em novas simulações.'),
      findsOneWidget,
    );
    expect(find.textContaining(_noDefault), findsOneWidget);
    await button(tester, 'Arquivar impressora');

    expect(db.printers.values.where((p) => p.isDefault), isEmpty);
    expect(db.printers[id]!.archived, isTrue);
    expect(find.text('Arquivada'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapOn(tester, find.byTooltip('Ações da impressora'));
    expect(find.text('Definir como padrão'), findsNothing);
    await tapOn(tester, find.text('Reativar'));
    expect(db.printers[id]!.archived, isFalse);
  });

  testWidgets('RN-004-06: reativar com nome repetido explica', (tester) async {
    db.add(printerInput('Bancada'), archived: true);
    final router = await openPrinters(tester, h, db);
    final id = db.printers.keys.single;
    db.add(printerInput('bancada'));
    router.go('/printers/$id');
    await tester.pumpAndSettle();
    await menu(tester, 'Reativar');

    expect(
      find.text(
        'Já existe uma impressora ativa com este nome. Renomeie uma delas '
        'antes de reativar.',
      ),
      findsOneWidget,
    );
    expect(db.printers[id]!.archived, isTrue);
  });

  testWidgets('RF-M004-02: excluir a padrão avisa e volta à lista', (
    tester,
  ) async {
    db.add(printerInput('Bancada'), isDefault: true);
    await open(tester);
    await menu(tester, 'Excluir');
    expect(
      find.textContaining('A impressora não pode ser recuperada.'),
      findsOneWidget,
    );
    expect(find.textContaining(_noDefault), findsOneWidget);
    await button(tester, 'Excluir impressora');

    expect(find.byType(PrinterDetailPage), findsNothing);
    expect(find.text('Impressora excluída.'), findsOneWidget);
    expect(db.printers, isEmpty);
  });

  testWidgets('CA-M004-03: em uso oferece arquivar', (tester) async {
    final id = db.add(printerInput('Bancada'));
    db.inUse.add(id);
    await open(tester);
    await menu(tester, 'Excluir');
    expect(find.textContaining(_noDefault), findsNothing);
    await button(tester, 'Excluir impressora');

    expect(find.text('Bancada não pode ser excluída'), findsOneWidget);
    expect(
      find.text(
        'Ela está em uso. Você pode arquivá-la: ela sai das escolhas e o '
        'histórico continua.',
      ),
      findsOneWidget,
    );
    await button(tester, 'Arquivar impressora');
    expect(db.printers[id]!.archived, isTrue);

    await menu(tester, 'Excluir');
    await button(tester, 'Excluir impressora');
    expect(find.widgetWithText(CfButton, 'Arquivar impressora'), findsNothing);
    await button(tester, 'Voltar');
    expect(db.printers, hasLength(1));
  });

  testWidgets('CA-M003-03: conflito avisa e relê', (tester) async {
    final id = db.add(printerInput('Bancada'));
    await open(tester);
    await db.update((id: id, version: 1), printerInput('Bancada'));
    db.failWrite = AppErrorCode.conflict;
    await menu(tester, 'Definir como padrão');
    expect(find.text(AppErrorCode.conflict.message), findsOneWidget);
  });

  testWidgets('RF-M004-02: editar pelo menu', (tester) async {
    db.add(printerInput('Bancada'));
    await open(tester);
    await menu(tester, 'Editar');
    expect(find.text('Editar impressora'), findsOneWidget);
  });
}
