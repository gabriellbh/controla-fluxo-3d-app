import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import 'printers_app.dart';
import 'printers_fakes.dart';

Future<void> _guidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  testWidgets('CA-M003-07: impressoras seguem as diretrizes de acesso', (
    tester,
  ) async {
    // Alta: um campo cortado pela rolagem pareceria um alvo pequeno.
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    final h = SessionHarness();
    final db = FakePrinters(FakeMaterials()..addType('PLA'));
    db.add(printerInput('Bancada', price: null), isDefault: true);
    await openMore(tester, h, db);
    await _guidelines(tester);
    await tapOn(tester, find.text('Impressoras'));
    await _guidelines(tester);
    await tapOn(tester, find.text('Bancada'));
    await _guidelines(tester);
    await tapOn(tester, find.text('Completar cadastro'));
    await _guidelines(tester);
    semantics.dispose();
  });
}
