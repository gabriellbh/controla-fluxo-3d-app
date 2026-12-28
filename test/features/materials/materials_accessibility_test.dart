import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import 'materials_app.dart';
import 'materials_fakes.dart';

Future<void> _guidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  testWidgets('CA-M003-06: rolo cadastrado só com ações do leitor de tela', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = SessionHarness();
    final db = FakeMaterials()..addType('PLA', '120.000000');
    await openMaterials(tester, h, db);
    Future<void> act(Pattern label) async {
      tester.semantics.tap(find.semantics.byLabel(label).first);
      await tester.pumpAndSettle();
    }

    await _guidelines(tester);
    await act('Novo rolo');
    await _guidelines(tester);
    await act('Salvar rolo');
    expect(
      find.semantics.byLabel('Escolha o tipo de material.'),
      findsAtLeast(1),
    );

    await act(RegExp('^Tipo de material'));
    await act(RegExp('^PLA'));
    await type(tester, 'Peso do filamento', '1000');
    await type(tester, 'Preço', '100');
    await tester.pump(const Duration(seconds: 2));
    await act('Salvar rolo');

    expect(db.rolls, hasLength(1));
    await _guidelines(tester);
    semantics.dispose();
  });

  testWidgets('CA-M003-07: tipos e folha de tipo seguem as diretrizes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = SessionHarness();
    final db = FakeMaterials()..addType('PLA', '120.000000');
    await openMaterials(tester, h, db);
    await tapOn(tester, find.text('Tipos'));
    await _guidelines(tester);
    await tapOn(tester, find.text('PLA'));
    await _guidelines(tester);
    await tapOn(tester, find.text('Editar'));
    await _guidelines(tester);
    await tapOn(tester, find.byTooltip('Fechar'));
    await tapOn(tester, find.byType(BackButton));
    await tapOn(tester, find.text('Rolos'));
    await tapOn(tester, find.byTooltip('Novo rolo'));
    await tapOn(tester, find.widgetWithText(CfSelectField, 'Tipo de material'));
    await _guidelines(tester);
    semantics.dispose();
  });
}
