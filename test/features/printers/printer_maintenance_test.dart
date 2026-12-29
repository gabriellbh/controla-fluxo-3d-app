import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import '../settings/settings_fakes.dart';
import 'printers_app.dart';
import 'printers_fakes.dart';

MaintenanceInput _direct(String? cost) => (
  mode: MaintenanceMode.direct,
  costPerHour: cost == null ? null : Decimal(cost),
  monthlyBudget: null,
  monthlyHours: null,
);

void main() {
  late SessionHarness h;
  late FakePrinters db;
  late FakeSettings settings;

  setUp(() {
    h = SessionHarness();
    db = FakePrinters(FakeMaterials());
    settings = FakeSettings(db.changes);
  });

  Future<void> open(WidgetTester tester, {String? own}) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db.add(printerInput('Bancada', maintenance: own));
    await openPrinters(tester, h, db, settings);
    await tapOn(tester, find.text('Bancada'));
  }

  testWidgets('CA-M006-08: sem a própria, mostra a geral e acompanha', (
    tester,
  ) async {
    settings.maintenance = _direct('0.2000');
    await open(tester);
    expect(find.text('Geral, R\$\u00a00,20/h'), findsOneWidget);

    await settings.saveMaintenance((
      id: settingsId,
      version: 1,
    ), _direct('0.3500'));
    await tester.pumpAndSettle();
    expect(find.text('Geral, R\$\u00a00,35/h'), findsOneWidget);
  });

  testWidgets('CA-M006-08: com a própria, mostra a dela', (tester) async {
    settings.maintenance = _direct('0.2000');
    await open(tester, own: '0.5000');
    expect(find.text('R\$\u00a00,50/h'), findsOneWidget);
    expect(find.textContaining('Geral'), findsNothing);
  });

  testWidgets('RF-M006-08: geral não configurada', (tester) async {
    await open(tester);
    expect(find.text('Geral, não configurada'), findsOneWidget);
  });

  testWidgets('RN-M006-01: sem ler os parâmetros, o detalhe abre', (
    tester,
  ) async {
    settings.failRead = AppErrorCode.unavailable;
    await open(tester);
    expect(find.text('Usa o valor geral de manutenção.'), findsOneWidget);
    expect(find.text('Valor de aquisição'), findsOneWidget);
  });
}
