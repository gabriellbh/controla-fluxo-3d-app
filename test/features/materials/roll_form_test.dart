import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/sao_paulo.dart';
import 'package:controla_fluxo_3d/features/materials/presentation/rolls/roll_form_values.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import 'materials_app.dart';
import 'materials_fakes.dart';

const _nbsp = '\u00a0';

RollValues _values({String? date, String weight = '1000', String? type = 't'}) {
  final weightParsed = parseDecimal(weight, decimals: 2);
  return (
    typeId: type,
    weight: weightParsed,
    price: parseDecimal('100', decimals: 2),
    shipping: const ParsedDecimal(null),
    brand: '',
    color: '',
    date: date,
    notes: '',
  );
}

void main() {
  late SessionHarness h;
  late FakeMaterials db;
  late String pla;

  setUp(() {
    h = SessionHarness();
    db = FakeMaterials();
    pla = db.addType('PLA');
  });

  Future<void> openNew(WidgetTester tester) async {
    await openMaterials(tester, h, db);
    await tapOn(tester, find.byTooltip('Novo rolo'));
  }

  Future<void> chooseType(WidgetTester tester, String name) async {
    await tapOn(tester, find.widgetWithText(CfSelectField, 'Tipo de material'));
    await tapOn(tester, find.text(name).last);
  }

  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.text('Salvar rolo'));

  testWidgets('CA-M005-01: os três custos durante a digitação', (tester) async {
    await openNew(tester);
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Informe o peso e o preço.'), findsOneWidget);

    await type(tester, 'Peso do filamento', '1000');
    await type(tester, 'Preço', '100');
    await type(tester, 'Frete (opcional)', '10');

    expect(find.text('R\$${_nbsp}110,00'), findsOneWidget);
    expect(find.text('R\$${_nbsp}0,1100/g'), findsOneWidget);
    expect(find.text('R\$${_nbsp}110,00/kg'), findsOneWidget);

    await type(tester, 'Peso do filamento', '0');
    expect(find.text('—'), findsNWidgets(3));
  });

  testWidgets('CA-M005-02: 750 g com total de 100 mostram 0,1333 por grama', (
    tester,
  ) async {
    await openNew(tester);
    await type(tester, 'Peso do filamento', '750');
    await type(tester, 'Preço', '100');
    expect(find.text('R\$${_nbsp}0,1333/g'), findsOneWidget);
  });

  testWidgets('RF-M005-03: salva, com o frete vazio como zero', (tester) async {
    await openNew(tester);
    await chooseType(tester, 'PLA');
    await type(tester, 'Peso do filamento', '1000');
    await type(tester, 'Preço', '100');
    await type(tester, 'Marca (opcional)', '  Nortefil ');
    await type(tester, 'Cor (opcional)', '   ');
    await save(tester);

    expect(find.text('Rolo salvo.'), findsOneWidget);
    final saved = db.rolls.values.single.input;
    expect(saved.materialTypeId, pla);
    expect(saved.shippingCost, Decimal('0'));
    expect(
      (saved.brand, saved.color, saved.purchaseDate, saved.notes),
      ('Nortefil', null, null, null),
    );
  });

  testWidgets('RF-M005-03: cada mensagem no campo certo', (tester) async {
    await openNew(tester);
    await type(tester, 'Peso do filamento', '0');
    await type(tester, 'Preço', '1000000');
    await save(tester);

    Finder under(String label, String message) => find.descendant(
      of: find.widgetWithText(CfField, label),
      matching: find.text(message),
    );
    expect(find.text('Escolha o tipo de material.'), findsOneWidget);
    expect(
      under('Peso do filamento', 'Informe um valor maior que zero.'),
      findsOneWidget,
    );
    expect(under('Preço', 'Informe um valor até 999.999,99.'), findsOneWidget);
    expect(db.writes, 0);
  });

  test('CA-M005-07: hoje em São Paulo vale e amanhã não', () {
    // 01h UTC de 29/12 ainda é 28/12 em São Paulo.
    final today = todayInSaoPaulo(() => DateTime.utc(2026, 12, 29, 1));
    expect(today, '2026-12-28');
    String? error(String date) =>
        validateRoll(_values(date: date), today: today)['date'];

    expect(error('2026-12-28'), isNull);
    expect(error('2026-12-29'), 'A data de compra não pode ser futura.');
    expect(error('1999-12-31'), 'Informe uma data a partir de 01/01/2000.');
    expect(error('2000-01-01'), isNull);
  });

  testWidgets('CA-M005-06: duplicar abre preenchido, sem data, e não altera', (
    tester,
  ) async {
    final original = db.addRoll(
      pla,
      brand: 'Nortefil',
      color: 'Preto',
      date: '2026-12-01',
      archived: true,
    );
    final router = await openMaterials(tester, h, db);
    router.go('/materials/new?from=$original');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Nortefil'), findsOneWidget);
    expect(find.text('01/12/2026'), findsNothing);
    await save(tester);

    expect(db.rolls, hasLength(2));
    expect(db.rolls[original]!.input.purchaseDate, '2026-12-01');
    final copy = db.rolls.entries.last.value;
    expect((copy.input.purchaseDate, copy.archived), (null, false));
  });

  testWidgets('RF-M005-08: duplicar o que não existe avisa', (tester) async {
    final router = await openMaterials(tester, h, db);
    router.go('/materials/new?from=nao-e-id');
    await tester.pumpAndSettle();
    expect(find.text('Este rolo não existe mais'), findsOneWidget);
  });

  testWidgets('CA-M003-03: conflito ao editar, e recarregar', (tester) async {
    final id = db.addRoll(pla, brand: 'Nortefil');
    final router = await openMaterials(tester, h, db);
    router.go('/materials/$id/edit');
    await tester.pumpAndSettle();
    await type(tester, 'Marca (opcional)', 'Outra');
    await db.rollRepository.archive((id: id, version: 1));
    await save(tester);
    expect(find.text('Outra pessoa alterou este registro'), findsOneWidget);
    await tapOn(tester, find.text('Recarregar'));
    expect(find.widgetWithText(TextField, 'Nortefil'), findsOneWidget);
  });

  testWidgets('RF-M005-03: sem os tipos, o formulário não abre', (
    tester,
  ) async {
    await openMaterials(tester, h, db);
    db.failRead = AppErrorCode.unavailable;
    await tapOn(tester, find.byTooltip('Novo rolo'));

    expect(find.text('Não foi possível carregar o formulário'), findsOneWidget);
    expect(find.text('Salvar rolo'), findsNothing);
    db.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Salvar rolo'), findsOneWidget);
  });

  testWidgets('RF-M005-03: o leitor de tela ouve os custos após 1 s', (
    tester,
  ) async {
    final announced = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
      SystemChannels.accessibility,
      (message) async {
        final data = (message! as Map)['data'] as Map;
        if (data['message'] case final String text) announced.add(text);
        return null;
      },
    );
    await openNew(tester);
    await type(tester, 'Peso do filamento', '1000');
    await tester.pump(const Duration(milliseconds: 600));
    await type(tester, 'Preço', '100');
    await tester.pump(const Duration(milliseconds: 600));
    expect(announced, isEmpty);
    await tester.pump(const Duration(milliseconds: 500));

    expect(announced.single, contains('por quilo'));
  });

  testWidgets(
    'CA-M003-07: formulário em 360 px a 200%, com os valores máximos',
    (tester) async {
      smallScreen(tester);
      await openNew(tester);
      await type(tester, 'Peso do filamento', '0,01');
      await type(tester, 'Preço', '999999,99');
      await type(tester, 'Frete (opcional)', '999999,99');
      await save(tester);
      expect(tester.takeException(), isNull);

      // Teclado aberto.
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
