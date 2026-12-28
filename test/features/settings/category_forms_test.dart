import 'dart:async';

import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/sao_paulo.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/settings/presentation/settings_area.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_app.dart';
import 'settings_fakes.dart';

void main() {
  late SessionHarness h;
  late FakeSettings db;
  final today = formatDate(todayInSaoPaulo());

  setUp(() {
    h = SessionHarness();
    db = FakeSettings();
  });

  Future<GoRouter> open(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = (
      settings: db,
      channels: FakeChannels(),
      changes: db.changes,
      forms: h.forms,
      defaultPrinter: () async => null,
    );
    final router = await pumpApp(
      tester,
      h,
      areas: [
        AppArea(
          path: SettingsRoutes.home,
          label: 'Configurações',
          icon: AppIcons.info,
          place: AreaPlace.more,
          builder: (context) => const Scaffold(body: Text('origem')),
          routes: (root) => categoryRoutes(deps, root),
        ),
      ],
    );
    await tapOn(tester, find.text('Configurações'));
    unawaited(router.push(location));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.widgetWithText(CfButton, 'Salvar'));

  String text(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).controller!.text;

  bool focused(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).focusNode!.hasFocus;

  group('energia', () {
    setUp(
      () => db.energy = (
        tariff: Decimal('0.950000'),
        updatedOn: '2026-12-01',
        notes: null,
      ),
    );

    testWidgets('CA-M006-07: mudar a tarifa sugere hoje, e voltar restaura', (
      tester,
    ) async {
      await open(tester, SettingsRoutes.energy('tariff'));
      expect(focused(tester, 'Tarifa de energia'), isTrue);
      expect(find.text('01/12/2026'), findsOneWidget);

      await type(tester, 'Tarifa de energia', '1,02');
      expect(find.text(today), findsOneWidget);
      await type(tester, 'Tarifa de energia', '0,95');
      expect(find.text('01/12/2026'), findsOneWidget);
    });

    testWidgets('CA-M006-07: apagar a tarifa apaga a data', (tester) async {
      await open(tester, SettingsRoutes.energy());
      await type(tester, 'Tarifa de energia', '');
      expect(find.text('01/12/2026'), findsNothing);
      await save(tester);
      expect(db.energy, (tariff: null, updatedOn: null, notes: null));
      expect(find.text('Energia salva.'), findsOneWidget);
      expect(find.text('origem'), findsOneWidget);
    });

    testWidgets('CA-M006-07: a data escolhida não é trocada', (tester) async {
      await open(tester, SettingsRoutes.energy());
      await tapOn(tester, find.text('01/12/2026'));
      await tapOn(tester, find.text('2'));
      await tapOn(tester, find.text('OK'));
      await type(tester, 'Tarifa de energia', '1,02');
      expect(find.text('02/12/2026'), findsOneWidget);
      await save(tester);
      expect(db.energy.updatedOn, '2026-12-02');
    });

    testWidgets('RN-006-09: tarifa sem data e data sem tarifa', (tester) async {
      await open(tester, SettingsRoutes.energy());
      await tapOn(tester, find.byTooltip('Limpar data'));
      await save(tester);
      expect(find.text('Informe a data da atualização.'), findsOneWidget);
      expect(db.writes, 0);

      await type(tester, 'Tarifa de energia', '');
      expect(find.text('Informe a data da atualização.'), findsNothing);
      await tapOn(tester, find.text('Escolher'));
      await tapOn(tester, find.text('OK'));
      await save(tester);
      expect(
        find.text('Informe o valor do kWh ou apague a data.'),
        findsOneWidget,
      );
    });

    testWidgets('CA-M003-03: conflito de outra categoria se resolve', (
      tester,
    ) async {
      await open(tester, SettingsRoutes.energy());
      await db.saveLabor(
        (id: settingsId, version: 1),
        (costPerHour: Decimal('30.00')),
      );
      await type(tester, 'Tarifa de energia', '1,02');
      await save(tester);
      await tapOn(tester, find.text('Recarregar'));
      expect(text(tester, 'Tarifa de energia'), '0,95');
      expect(find.text('01/12/2026'), findsOneWidget);

      await type(tester, 'Tarifa de energia', '1,02');
      expect(find.text(today), findsOneWidget);
      await save(tester);
      expect(db.energy.tariff, Decimal('1.020000'));
    });
  });

  group('manutenção', () {
    testWidgets('CA-M006-01: 60,00 em 300 h mostram 0,20/h; 0 h é recusado', (
      tester,
    ) async {
      await open(tester, SettingsRoutes.maintenance());
      await tapOn(tester, find.text('Orçamento por mês'));
      expect(find.text('—'), findsOneWidget);
      expect(
        find.text('Informe o orçamento e as horas mensais.'),
        findsOneWidget,
      );
      await type(tester, 'Orçamento por mês', '60');
      await type(tester, 'Horas de impressão por mês', '300');
      expect(find.text('R\$\u00a00,20/h'), findsOneWidget);
      expect(find.text('R\$\u00a060,00 ÷ 300\u00a0h'), findsOneWidget);

      await type(tester, 'Horas de impressão por mês', '0');
      await save(tester);
      expect(find.text('Informe um valor maior que zero.'), findsOneWidget);
      expect(db.writes, 0);
    });

    testWidgets('CA-M006-01: só orçamento ou só horas é recusado', (
      tester,
    ) async {
      await open(tester, SettingsRoutes.maintenance('costPerHour'));
      await type(tester, 'Orçamento por mês, não usado agora', '60');
      await save(tester);
      const message =
          'Preencha o orçamento e as horas, ou deixe os dois vazios.';
      expect(find.text(message), findsOneWidget);
      await type(tester, 'Orçamento por mês, não usado agora', '');
      expect(find.text(message), findsNothing);
    });

    testWidgets('CA-M006-05: trocar o modo duas vezes mantém o digitado', (
      tester,
    ) async {
      db.fill();
      await open(tester, SettingsRoutes.maintenance('monthlyHours'));
      expect(focused(tester, 'Horas de impressão por mês'), isTrue);
      await type(tester, 'Orçamento por mês', '90');
      await tapOn(tester, find.text('Valor por hora'));
      await type(tester, 'Valor por hora', '0,5');
      expect(text(tester, 'Orçamento por mês, não usado agora'), '90,00');
      await tapOn(tester, find.text('Orçamento por mês'));
      expect(text(tester, 'Orçamento por mês'), '90,00');
      expect(text(tester, 'Valor por hora, não usado agora'), '0,5');
      await tapOn(tester, find.text('Valor por hora'));
      await save(tester);

      expect(db.maintenance, (
        mode: MaintenanceMode.direct,
        costPerHour: Decimal('0.5000'),
        monthlyBudget: Decimal('90.00'),
        monthlyHours: 300,
      ));
    });
  });

  testWidgets('RF-M006-02: mão de obra salva e volta à origem', (tester) async {
    await open(tester, SettingsRoutes.labor);
    await type(tester, 'Valor da hora de trabalho', '30');
    await save(tester);
    expect(db.labor, (costPerHour: Decimal('30.00')));
    expect(find.text('origem'), findsOneWidget);
  });

  testWidgets('RF-M006-02: a reserva para falhas é obrigatória', (
    tester,
  ) async {
    await open(tester, SettingsRoutes.production);
    await type(tester, 'Reserva para falhas', '');
    await save(tester);
    expect(find.text('Preencha este campo.'), findsOneWidget);
    await type(tester, 'Reserva para falhas', '100');
    await save(tester);
    expect(find.text('Informe um valor até 99,99.'), findsOneWidget);
    await type(tester, 'Reserva para falhas', '5');
    await save(tester);
    expect(db.production.failureRate, Decimal('5.00'));
  });
}
