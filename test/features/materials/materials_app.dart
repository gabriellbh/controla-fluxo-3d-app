import 'package:controla_fluxo_3d/features/materials/presentation/materials_area.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import 'materials_fakes.dart';

/// O aplicativo com a área de materiais sobre o banco em memória, aberto em
/// "Mais" → "Materiais".
Future<GoRouter> openMaterials(
  WidgetTester tester,
  SessionHarness h,
  FakeMaterials db,
) async {
  final router = await pumpApp(
    tester,
    h,
    areas: [
      materialsArea((
        types: db.typeRepository,
        rolls: db.rollRepository,
        changes: db.changes,
        forms: h.forms,
      )),
    ],
  );
  await tapOn(tester, find.text('Materiais'));
  return router;
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Campo pelo rótulo visível.
Finder fieldNamed(String label) => find.descendant(
  of: find.widgetWithText(CfField, label),
  matching: find.byType(TextField),
);

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(fieldNamed(label));
  await tester.enterText(fieldNamed(label), text);
  await tester.pump();
}

/// 360 px de largura com fonte em 200%.
void smallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}
