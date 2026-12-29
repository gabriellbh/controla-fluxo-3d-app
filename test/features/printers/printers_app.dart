import 'package:controla_fluxo_3d/features/printers/presentation/printers_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../settings/settings_fakes.dart';
import 'printers_fakes.dart';

/// O aplicativo com a área de impressoras sobre o banco em memória.
Future<GoRouter> openMore(
  WidgetTester tester,
  SessionHarness h,
  FakePrinters db, [
  FakeSettings? settings,
]) async {
  final router = await pumpApp(
    tester,
    h,
    areas: [
      printersArea((
        printers: db,
        types: db.materials.typeRepository,
        settings: settings ?? FakeSettings(db.changes),
        changes: db.changes,
        forms: h.forms,
      )),
    ],
  );
  return router;
}

Future<GoRouter> openPrinters(
  WidgetTester tester,
  SessionHarness h,
  FakePrinters db, [
  FakeSettings? settings,
]) async {
  final router = await openMore(tester, h, db, settings);
  await tapOn(tester, find.text('Impressoras'));
  return router;
}
