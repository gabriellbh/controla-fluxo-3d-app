import 'package:controla_fluxo_3d/core/decimal.dart';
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
const _maxMessage =
    'A potência máxima deve ser maior ou igual às potências médias.';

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

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openNew(WidgetTester tester) async {
    tall(tester);
    await openPrinters(tester, h, db);
    await tapOn(tester, find.byTooltip('Nova impressora'));
  }

  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.text('Salvar impressora'));

  Finder under(String label, String message) => find.descendant(
    of: find.widgetWithText(CfField, label),
    matching: find.text(message),
  );

  testWidgets('CA-M004-02: a depreciação muda a cada tecla', (tester) async {
    await openNew(tester);
    expect(
      find.text('Informe o valor de aquisição e a vida útil.'),
      findsOneWidget,
    );
    await type(tester, 'Valor de aquisição (opcional)', '2400');
    expect(find.text('—'), findsOneWidget);
    await type(tester, 'Vida útil (opcional)', '6000');
    expect(find.text('R\$${_nbsp}0,40/h'), findsOneWidget);
    await type(tester, 'Vida útil (opcional)', '4800');
    expect(find.text('R\$${_nbsp}0,50/h'), findsOneWidget);
  });

  testWidgets('RF-M004-04: salva com a potência dos materiais preenchidos', (
    tester,
  ) async {
    await openNew(tester);
    await type(tester, 'Nome', ' Bancada ');
    await type(tester, 'Fabricante (opcional)', 'Bambu');
    await type(tester, 'PLA (opcional)', '95');
    await type(tester, 'Manutenção por hora (opcional)', '0,1234');
    await save(tester);

    expect(find.text('Impressora salva.'), findsOneWidget);
    final saved = db.printers.values.single.input;
    expect(
      (saved.name, saved.manufacturer, saved.model),
      ('Bancada', 'Bambu', null),
    );
    expect(saved.purchasePrice, isNull);
    expect(saved.maintenanceCostPerHour, Decimal('0.1234'));
    expect(saved.materialPowers, [
      (materialTypeId: pla, power: Decimal('95.00')),
    ]);
  });

  testWidgets('RF-M004-03: cada mensagem no campo certo', (tester) async {
    await openNew(tester);
    expect(find.text('Usa o valor geral de manutenção.'), findsOneWidget);
    await type(tester, 'Vida útil (opcional)', '0');
    await type(tester, 'Potência padrão (opcional)', '0');
    await type(tester, 'Valor de aquisição (opcional)', '10000000000');
    await type(tester, 'PETG (opcional)', '1000000');
    await save(tester);

    expect(under('Nome', 'Preencha este campo.'), findsOneWidget);
    expect(
      under('Vida útil (opcional)', 'Informe um valor maior que zero.'),
      findsOneWidget,
    );
    expect(
      under('Potência padrão (opcional)', 'Informe um valor maior que zero.'),
      findsOneWidget,
    );
    expect(
      under(
        'Valor de aquisição (opcional)',
        'Informe um valor até 9.999.999.999,99.',
      ),
      findsOneWidget,
    );
    expect(
      under('PETG (opcional)', 'Informe um valor até 999.999,99.'),
      findsOneWidget,
    );
    await type(tester, 'Vida útil (opcional)', '1,5');
    await save(tester);
    expect(
      under('Vida útil (opcional)', 'Use um número inteiro.'),
      findsOneWidget,
    );
    expect(db.writes, 0);
  });

  testWidgets('CA-M004-04: máxima menor que um material, junto ao campo', (
    tester,
  ) async {
    await openNew(tester);
    await type(tester, 'Nome', 'X');
    await type(tester, 'Potência padrão (opcional)', '80');
    await type(tester, 'Potência máxima (opcional)', '90');
    await type(tester, 'PLA (opcional)', '95');
    await save(tester);
    expect(under('Potência máxima (opcional)', _maxMessage), findsOneWidget);
    expect(db.writes, 0);

    // Depois do primeiro erro, acompanha qualquer potência.
    await type(tester, 'PLA (opcional)', '90');
    expect(find.text(_maxMessage), findsNothing);
    await type(tester, 'Potência padrão (opcional)', '91');
    expect(find.text(_maxMessage), findsOneWidget);
    await type(tester, 'Potência padrão (opcional)', '90');
    await save(tester);
    expect(db.printers, hasLength(1));
  });

  testWidgets('RN-004-06: nome repetido aparece no campo', (tester) async {
    db.add(printerInput('Bancada'));
    await openNew(tester);
    await type(tester, 'Nome', 'bancada');
    await save(tester);
    expect(
      under('Nome', 'Já existe um registro com estes dados.'),
      findsOneWidget,
    );
  });

  testWidgets('CA-M003-03: editar, conflito e recarregar', (tester) async {
    tall(tester);
    final id = db.add(
      printerInput('Bancada', max: '150.00', powers: {pla: '95.00'}),
    );
    final router = await openPrinters(tester, h, db);
    router.go('/printers/$id/edit');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '2.400,00'), findsOneWidget);
    expect(find.widgetWithText(TextField, '6.000'), findsOneWidget);
    expect(find.widgetWithText(TextField, '95'), findsOneWidget);
    await type(tester, 'Nome', 'Outra');
    await db.setDefault((id: id, version: 1));
    await save(tester);
    expect(find.text('Outra pessoa alterou este registro'), findsOneWidget);
    await tapOn(tester, find.text('Recarregar'));
    expect(find.widgetWithText(TextField, 'Bancada'), findsOneWidget);
  });

  testWidgets('CA-M003-03: excluída durante a edição', (tester) async {
    tall(tester);
    final id = db.add(printerInput('Bancada'));
    final router = await openPrinters(tester, h, db);
    router.go('/printers/$id/edit');
    await tester.pumpAndSettle();
    await type(tester, 'Nome', 'Outra');
    db.printers.remove(id);
    await save(tester);
    expect(find.text('Este registro foi excluído.'), findsOneWidget);
    expect(find.text('Salvar impressora'), findsNothing);
  });

  testWidgets('RF-M004-03: sem os tipos, o formulário não abre', (
    tester,
  ) async {
    await openPrinters(tester, h, db);
    materials.failRead = AppErrorCode.unavailable;
    await tapOn(tester, find.byTooltip('Nova impressora'));
    expect(find.text('Não foi possível carregar o formulário'), findsOneWidget);
    expect(find.text('Salvar impressora'), findsNothing);
  });

  for (final (focus, label) in [
    ('purchasePrice', 'Valor de aquisição (opcional)'),
    ('lifespanHours', 'Vida útil (opcional)'),
    ('defaultPower', 'Potência padrão (opcional)'),
  ]) {
    testWidgets('CA-M004-05: ?focus=$focus rola e foca o campo', (
      tester,
    ) async {
      final id = db.add(printerInput('X', price: null));
      final router = await openPrinters(tester, h, db);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      router.go('/printers/$id/edit?focus=$focus');
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(fieldNamed(label)).focusNode!.hasFocus,
        isTrue,
      );
      expect(tester.getRect(fieldNamed(label)).bottom, lessThan(640));
    });
  }

  testWidgets('RF-M004-05: outro valor de focus é ignorado', (tester) async {
    final id = db.add(printerInput('X'));
    final router = await openPrinters(tester, h, db);
    router.go('/printers/$id/edit?focus=notes');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      FocusManager.instance.primaryFocus?.context?.widget,
      isNot(isA<EditableText>()),
    );
  });

  testWidgets('CA-M004-08: tipo excluído explica, mantém e libera salvar', (
    tester,
  ) async {
    final nylon = materials.addType('Nylon');
    await openNew(tester);
    tester.view.physicalSize = const Size(400, 640);
    await tester.pumpAndSettle();
    await type(tester, 'Nome', 'Bancada');
    await type(tester, 'PLA (opcional)', '80');
    await type(tester, 'Nylon (opcional)', '90');
    materials.types.remove(nylon);
    await save(tester);

    const message =
        'O tipo Nylon foi excluído. Apague a potência dele para salvar.';
    expect(find.text(message), findsOneWidget);
    // A mensagem fica à vista, no topo.
    expect(tester.getRect(find.text(message)).top, greaterThan(0));
    expect(tester.getRect(find.text(message)).bottom, lessThan(640));
    expect(find.widgetWithText(TextField, 'Bancada'), findsOneWidget);
    expect(find.widgetWithText(TextField, '90'), findsOneWidget);
    expect(db.printers, isEmpty);

    await type(tester, 'Nylon (opcional)', '');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
    expect(find.widgetWithText(CfField, 'Nylon (opcional)'), findsNothing);
    await save(tester);
    expect(db.printers.values.single.input.materialPowers, hasLength(1));
  });

  testWidgets('CA-M003-07: formulário em 360 px a 200%', (tester) async {
    smallScreen(tester);
    materials.addType('Poliacetal reforçado com fibra');
    await openPrinters(tester, h, db);
    await tapOn(tester, find.byTooltip('Nova impressora'));
    await save(tester);
    expect(tester.takeException(), isNull);
  });
}
