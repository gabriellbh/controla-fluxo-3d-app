import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import 'printers_app.dart';
import 'printers_fakes.dart';

const _nbsp = '\u00a0';

void main() {
  late SessionHarness h;
  late FakePrinters db;

  setUp(() {
    h = SessionHarness();
    db = FakePrinters(FakeMaterials());
  });

  testWidgets('RF-M004-01: completa, incompleta com o que falta e padrão', (
    tester,
  ) async {
    db.add(
      printerInput('A1 Mini', model: 'A1', price: null, hours: null),
      isDefault: true,
    );
    db.add(printerInput('Bancada 2', power: '120.00', hours: 8000));
    await openPrinters(tester, h, db);

    expect(find.text('A1 · 80${_nbsp}W · depreciação —'), findsOneWidget);
    expect(find.text('Falta valor de aquisição e vida útil'), findsOneWidget);
    expect(find.text('Incompleta'), findsOneWidget);
    expect(find.text('Padrão'), findsOneWidget);
    expect(
      find.text('120${_nbsp}W · depreciação R\$${_nbsp}0,30/h'),
      findsOneWidget,
    );
    expect(find.text('Completa'), findsOneWidget);
  });

  testWidgets('RF-M004-01: arquivada só com o filtro', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db.add(printerInput('Velha'), archived: true);
    await openPrinters(tester, h, db);
    expect(find.text('Nenhuma impressora ativa'), findsOneWidget);
    expect(find.widgetWithText(CfButton, 'Nova impressora'), findsOneWidget);

    await tapOn(tester, find.text('Filtros'));
    await tapOn(tester, find.widgetWithText(CfChip, 'Arquivadas'));
    await tapOn(tester, find.text('Ver impressoras'));

    expect(find.text('Filtros: 1'), findsOneWidget);
    expect(find.text('Velha'), findsOneWidget);
    expect(find.text('Arquivada'), findsOneWidget);
  });

  testWidgets('RF-M004-01: busca e filtro de cadastro', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db.add(printerInput('Um', manufacturer: 'Bambu'));
    db.add(printerInput('Dois', price: null));
    await openPrinters(tester, h, db);
    await tester.enterText(find.byType(TextField), 'bambu');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Um'), findsOneWidget);
    expect(find.text('Dois'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 500));

    await tapOn(tester, find.text('Filtros'));
    await tapOn(tester, find.widgetWithText(CfChip, 'Incompletas'));
    await tapOn(tester, find.widgetWithText(CfChip, 'Maior potência'));
    await tapOn(tester, find.text('Ver impressoras'));
    expect(find.text('Dois'), findsOneWidget);
    expect(find.text('Um'), findsNothing);
  });

  for (final (incomplete, text) in [
    (0, 'Potência e depreciação'),
    (1, '1 cadastro incompleto'),
    (2, '2 cadastros incompletos'),
  ]) {
    testWidgets('RF-M004-07: em "Mais", $text', (tester) async {
      for (var i = 0; i < incomplete; i++) {
        db.add(printerInput('P$i', price: null));
      }
      db.add(printerInput('Arquivada', price: null), archived: true);
      await openMore(tester, h, db);
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('RF-M004-07: contagem que falha volta ao texto fixo', (
    tester,
  ) async {
    db.add(printerInput('P', price: null));
    db.failRead = AppErrorCode.unavailable;
    await openMore(tester, h, db);
    expect(find.text('Potência e depreciação'), findsOneWidget);
  });

  testWidgets('RF-M004-07: a contagem acompanha as mudanças', (tester) async {
    await openMore(tester, h, db);
    await db.create(printerInput('Nova', price: null));
    await tester.pumpAndSettle();
    expect(find.text('1 cadastro incompleto'), findsOneWidget);
  });

  testWidgets('CA-M003-07: lista e filtros em 360 px a 200%', (tester) async {
    smallScreen(tester);
    db.add(
      printerInput(
        'Impressora de nome muito comprido da bancada do fundo',
        model: 'Modelo também comprido',
        price: null,
        hours: null,
        power: null,
      ),
      isDefault: true,
    );
    await openPrinters(tester, h, db);
    expect(tester.takeException(), isNull);
    await tapOn(tester, find.text('Filtros'));
    expect(tester.takeException(), isNull);
  });
}
