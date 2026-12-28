import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import 'printers_app.dart';
import 'printers_fakes.dart';

const _nbsp = '\u00a0';
const _estimates =
    'Estimativas iniciais. Ajuste-as conforme o consumo da sua impressora.';

void main() {
  late SessionHarness h;
  late FakeMaterials materials;
  late FakePrinters db;
  late String pla;

  setUp(() {
    h = SessionHarness();
    materials = FakeMaterials();
    pla = materials.addType('PLA');
    materials.addType('PETG');
    db = FakePrinters(materials);
  });

  Future<void> open(WidgetTester tester, String name) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openPrinters(tester, h, db);
    await tapOn(tester, find.text(name));
  }

  Finder value(String label, String text) => find.descendant(
    of: find.widgetWithText(CfKeyValue, label),
    matching: find.text(text),
  );

  testWidgets('RF-M004-02: todos os campos, depreciação e autoria', (
    tester,
  ) async {
    db.add(
      printerInput(
        'Bancada',
        manufacturer: 'Bambu',
        model: 'A1',
        max: '150.00',
        standby: '7.00',
        notes: 'Perto da janela',
        powers: {pla: '95.00'},
      ),
    );
    await open(tester, 'Bancada');

    for (final (label, text) in [
      ('Fabricante', 'Bambu'),
      ('Modelo', 'A1'),
      ('Valor de aquisição', 'R\$${_nbsp}2.400,00'),
      ('Vida útil', '6.000${_nbsp}h'),
      ('Depreciação por hora', 'R\$${_nbsp}0,40/h'),
      ('Potência padrão', '80${_nbsp}W'),
      ('Potência máxima', '150${_nbsp}W'),
      ('Potência em standby', '7${_nbsp}W'),
      ('Manutenção', 'Usa o valor geral de manutenção.'),
      ('Observações', 'Perto da janela'),
      ('PLA', '95${_nbsp}W'),
      ('PETG', '—'),
    ]) {
      expect(value(label, text), findsOneWidget, reason: label);
    }
    expect(find.text('Completa'), findsOneWidget);
    expect(find.text('Cadastrado por Ana em 05/12/2026'), findsOneWidget);
    expect(find.text('Completar cadastro'), findsNothing);
    expect(find.text(_estimates), findsNothing);
  });

  testWidgets('CA-M004-05: completar cadastro foca o que falta e completa', (
    tester,
  ) async {
    db.add(
      printerInput('A1 Mini', price: null, hours: null),
      isDefault: true,
      estimated: true,
    );
    await open(tester, 'A1 Mini');
    expect(
      find.textContaining('Falta valor de aquisição e vida útil.'),
      findsOneWidget,
    );
    expect(find.textContaining('não mostram o preço.'), findsOneWidget);
    expect(find.text(_estimates), findsOneWidget);
    await tapOn(tester, find.widgetWithText(CfButton, 'Completar cadastro'));

    final price = tester.widget<TextField>(
      fieldNamed('Valor de aquisição (opcional)'),
    );
    expect(price.focusNode!.hasFocus, isTrue);
    await type(tester, 'Valor de aquisição (opcional)', '2400');
    await type(tester, 'Vida útil (opcional)', '6000');
    await tapOn(tester, find.text('Salvar impressora'));

    expect(find.text('Completa'), findsOneWidget);
    expect(find.text('Completar cadastro'), findsNothing);
  });

  testWidgets('RF-M004-05: falta só a potência', (tester) async {
    db.add(printerInput('X', power: null));
    await open(tester, 'X');
    await tapOn(tester, find.widgetWithText(CfButton, 'Completar cadastro'));
    final power = tester.widget<TextField>(
      fieldNamed('Potência padrão (opcional)'),
    );
    expect(power.focusNode!.hasFocus, isTrue);
  });

  testWidgets('CA-M003-07: detalhe em 360 px a 200%', (tester) async {
    smallScreen(tester);
    db.add(
      printerInput(
        'Impressora de nome muito comprido da bancada',
        price: '9999999999.99',
        hours: null,
      ),
      isDefault: true,
      estimated: true,
    );
    await openPrinters(tester, h, db);
    await tapOn(
      tester,
      find.text('Impressora de nome muito comprido da bancada'),
    );
    expect(tester.takeException(), isNull);
  });
}
