import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import 'materials_app.dart';
import 'materials_fakes.dart';

void main() {
  late SessionHarness h;
  late FakeMaterials db;

  setUp(() {
    h = SessionHarness();
    db = FakeMaterials();
  });

  Future<void> openPicker(WidgetTester tester) async {
    await openMaterials(tester, h, db);
    await tapOn(tester, find.byTooltip('Novo rolo'));
    await tapOn(tester, find.widgetWithText(CfSelectField, 'Tipo de material'));
  }

  Finder selected(String name) => find.descendant(
    of: find.widgetWithText(CfSelectField, 'Tipo de material'),
    matching: find.text(name),
  );

  Future<void> create(WidgetTester tester, String name) async {
    await tapOn(tester, find.widgetWithText(CfButton, 'Criar tipo'));
    await type(tester, 'Nome do tipo', name);
    await tapOn(tester, find.widgetWithText(CfButton, 'Salvar tipo'));
  }

  testWidgets('RF-M005-04: o tipo criado já vem escolhido e fica salvo', (
    tester,
  ) async {
    await openPicker(tester);
    await tapOn(tester, find.widgetWithText(CfButton, 'Criar tipo'));
    expect(
      find.text('O tipo fica salvo mesmo se você não salvar o rolo.'),
      findsOneWidget,
    );
    await type(tester, 'Nome do tipo', ' Nylon ');
    await tapOn(tester, find.widgetWithText(CfButton, 'Salvar tipo'));

    expect(selected('Nylon'), findsOneWidget);
    expect(db.types.values.single.name, 'Nylon');
    await tapOn(tester, find.byTooltip('Fechar'));
    if (find.text('Descartar e sair').evaluate().isNotEmpty) {
      await tapOn(tester, find.text('Descartar e sair'));
    }
    expect(db.types, hasLength(1));
    expect(db.rolls, isEmpty);
  });

  testWidgets('RF-M005-04: nome repetido aparece na folha, que não fecha', (
    tester,
  ) async {
    db.addType('PLA');
    await openPicker(tester);
    await create(tester, 'pla');

    expect(find.text('Já existe um registro com estes dados.'), findsOneWidget);
    expect(find.text('Salvar tipo'), findsOneWidget);
    expect(db.types, hasLength(1));
  });

  testWidgets('CA-M003-04: falha ao criar fica na folha', (tester) async {
    await openPicker(tester);
    db.failWrite = AppErrorCode.unavailable;
    await create(tester, 'Nylon');

    expect(find.text(AppErrorCode.unavailable.message), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Nylon'), findsOneWidget);
  });

  testWidgets('CA-M005-04: tipo excluído explica e mantém o digitado', (
    tester,
  ) async {
    final pla = db.addType('PLA');
    db.addType('PETG');
    await openPicker(tester);
    await tapOn(tester, find.text('PLA').last);
    await type(tester, 'Peso do filamento', '1000');
    await type(tester, 'Preço', '100');
    await type(tester, 'Marca (opcional)', 'Nortefil');
    db.types.remove(pla);
    await tapOn(tester, find.text('Salvar rolo'));

    expect(find.text('Este tipo foi excluído. Escolha outro.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Nortefil'), findsOneWidget);
    expect(find.widgetWithText(TextField, '1.000'), findsOneWidget);
    // As opções foram relidas.
    await tapOn(tester, find.widgetWithText(CfSelectField, 'Tipo de material'));
    expect(find.text('PLA'), findsNothing);
    await tapOn(tester, find.text('PETG'));
    await tapOn(tester, find.text('Salvar rolo'));
    expect(db.rolls, hasLength(1));
  });
}
