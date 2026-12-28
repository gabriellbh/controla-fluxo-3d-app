import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_app.dart';
import '../printers/printers_fakes.dart';
import 'settings_app.dart';

const _pendingTitle = 'Falta configurar';

void main() {
  late SessionHarness h;
  late SettingsWorld world;

  setUp(() {
    h = SessionHarness();
    world = SettingsWorld();
  });

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(WidgetTester tester) async {
    tall(tester);
    await openSettings(tester, h, world);
  }

  void configureAll() {
    world.settings.fill();
    world.channels.add(channelInput('Shopee'), isDefault: true);
  }

  Future<void> save(WidgetTester tester, String label) =>
      tapOn(tester, find.widgetWithText(CfButton, label));

  bool focused(WidgetTester tester, String label) =>
      tester.widget<TextField>(fieldNamed(label)).focusNode!.hasFocus;

  testWidgets('RF-M006-10: "Configurações" em "Mais"', (tester) async {
    await openMoreWithSettings(tester, h, world);
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Custos e canais'), findsOneWidget);
  });

  testWidgets('RF-M006-02: valores atuais, apoios e autoria', (tester) async {
    configureAll();
    world.channels.addBlank('Loja própria');
    await open(tester);

    for (final text in [
      'R\$\u00a00,95/kWh',
      'Atualizada em 01/12/2026',
      'R\$\u00a00,20/h',
      'R\$\u00a060,00 por mês ÷ 300\u00a0h',
      'R\$\u00a030,00/h',
      'Valor da hora de trabalho',
      '5,00%',
      'Reserva para falhas',
      'Canais de venda',
      '2',
      '1 não configurado',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('Cadastrado por Ana'), findsOneWidget);
  });

  testWidgets('CA-M006-11: com tudo configurado, o bloco não aparece', (
    tester,
  ) async {
    configureAll();
    world.printers.add(printerInput('A1 Mini'), isDefault: true);
    // Canal não configurado que não é o padrão fica só na contagem.
    world.channels.addBlank('Loja própria');
    await open(tester);
    expect(find.text(_pendingTitle), findsNothing);
  });

  testWidgets('RF-M006-01: instalação nova lista o que falta', (tester) async {
    await open(tester);
    expect(find.text(_pendingTitle), findsOneWidget);
    for (final text in [
      'Tarifa de energia',
      'Manutenção geral',
      'Usada por impressoras sem manutenção própria.',
      'Necessário quando houver tempo de trabalho.',
      'Canal padrão',
      'Sem ele, escolha o canal e informe as taxas em cada simulação.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Não configurado'), findsNWidgets(3));
  });

  testWidgets('CA-M006-06: a tarifa volta ao resumo já atualizado', (
    tester,
  ) async {
    await open(tester);
    await tapOn(tester, find.text('Tarifa de energia'));
    expect(focused(tester, 'Tarifa de energia'), isTrue);
    await type(tester, 'Tarifa de energia', '1,05');
    await save(tester, 'Salvar');

    expect(find.text('R\$\u00a01,05/kWh'), findsOneWidget);
    expect(find.text('Tarifa de energia'), findsNothing);
  });

  testWidgets('RF-M006-01: manutenção abre no primeiro campo vazio do modo', (
    tester,
  ) async {
    world.settings.maintenance = (
      mode: MaintenanceMode.budget,
      costPerHour: null,
      monthlyBudget: null,
      monthlyHours: null,
    );
    await open(tester);
    await tapOn(tester, find.text('Manutenção geral'));
    expect(focused(tester, 'Orçamento por mês'), isTrue);
  });

  testWidgets('RF-M006-01: valor da hora leva à mão de obra', (tester) async {
    await open(tester);
    await tapOn(
      tester,
      find.text('Necessário quando houver tempo de trabalho.'),
    );
    await type(tester, 'Valor da hora de trabalho', '30');
    await save(tester, 'Salvar');
    expect(
      find.text('Necessário quando houver tempo de trabalho.'),
      findsNothing,
    );
  });

  testWidgets('RF-M006-01: sem canal padrão leva à lista', (tester) async {
    await open(tester);
    await tapOn(tester, find.text('Canal padrão'));
    expect(find.text('Nenhum canal ativo'), findsOneWidget);
  });

  testWidgets('CA-M006-06: taxas do canal padrão, na comissão, e volta', (
    tester,
  ) async {
    world.settings.fill();
    world.channels.addBlank('Loja própria', isDefault: true);
    await open(tester);
    await tapOn(tester, find.text('Taxas do canal Loja própria'));
    expect(focused(tester, 'Comissão'), isTrue);
    for (final label in [
      'Comissão',
      'Imposto',
      'Margem',
      'Taxa fixa',
      'Embalagem por peça',
    ]) {
      await type(tester, label, '0');
    }
    await save(tester, 'Salvar canal');

    expect(find.text('Custos do negócio'), findsOneWidget);
    expect(find.text(_pendingTitle), findsNothing);
  });

  testWidgets('RF-M006-01: impressora padrão incompleta, e volta', (
    tester,
  ) async {
    configureAll();
    world.printers.add(
      printerInput('A1 Mini', price: null, hours: null),
      isDefault: true,
    );
    // Outra incompleta não entra.
    world.printers.add(printerInput('Outra', power: null));
    await open(tester);
    expect(
      find.text('Valor de aquisição e vida útil da A1 Mini'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Completar'));
    expect(focused(tester, 'Valor de aquisição (opcional)'), isTrue);
    await type(tester, 'Valor de aquisição (opcional)', '2400');
    await type(tester, 'Vida útil (opcional)', '6000');
    await save(tester, 'Salvar impressora');

    expect(find.text('Custos do negócio'), findsOneWidget);
    expect(find.text(_pendingTitle), findsNothing);
  });

  testWidgets('RN-M006-02: a falha do canal afeta só o item dele', (
    tester,
  ) async {
    world.settings.fill();
    world.channels.add(channelInput('Shopee'), isDefault: true);
    world.channels.failDefault = AppErrorCode.unavailable;
    await open(tester);

    expect(
      find.text('Não foi possível verificar o canal padrão.'),
      findsOneWidget,
    );
    expect(find.text('R\$\u00a00,95/kWh'), findsOneWidget);
    expect(find.text('Canais de venda'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    world.channels.failDefault = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text(_pendingTitle), findsNothing);
  });

  testWidgets('RN-M006-02: a falha da impressora afeta só o item dela', (
    tester,
  ) async {
    configureAll();
    world.settings.labor = (costPerHour: null);
    world.printers.failRead = AppErrorCode.unavailable;
    await open(tester);
    expect(
      find.text('Não foi possível verificar a impressora padrão.'),
      findsOneWidget,
    );
    expect(
      find.text('Necessário quando houver tempo de trabalho.'),
      findsOneWidget,
    );
    world.printers.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(
      find.text('Não foi possível verificar a impressora padrão.'),
      findsNothing,
    );
  });

  testWidgets('RF-M006-02: falha nos valores não derruba os canais', (
    tester,
  ) async {
    configureAll();
    world.settings.failRead = AppErrorCode.unavailable;
    await open(tester);
    expect(
      find.text('Não foi possível carregar as configurações.'),
      findsOneWidget,
    );
    expect(find.text('Canais de venda'), findsOneWidget);

    world.settings.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('R\$\u00a00,95/kWh'), findsOneWidget);
  });

  testWidgets('CA-M006-09: a troca do padrão atualiza o resumo', (
    tester,
  ) async {
    world.settings.fill();
    final id = world.channels.add(channelInput('Shopee'));
    await open(tester);
    expect(find.text('Canal padrão'), findsOneWidget);
    await world.channels.setDefault((id: id, version: 1));
    await tester.pumpAndSettle();
    expect(find.text(_pendingTitle), findsNothing);
  });

  testWidgets('CA-M006-12: telas em 360 px com fonte em 200%', (tester) async {
    final channel = world.channels.add(
      channelInput('Marketplace com um nome bem comprido'),
      isDefault: true,
    );
    world.printers.add(
      printerInput('Bambu Lab A1 Mini', price: null, hours: null, power: null),
      isDefault: true,
    );
    world.settings.fill();
    world.settings.labor = (costPerHour: null);
    world.settings.energy = (
      tariff: Decimal('999999.999999'),
      updatedOn: '2026-12-01',
      notes: null,
    );
    final router = await openSettings(tester, h, world);
    smallScreen(tester);
    await tester.pumpAndSettle();

    Future<void> scrollThrough(String location) async {
      final scrollable = find.byType(Scrollable).hitTestable().first;
      final position = tester.state<ScrollableState>(scrollable).position;
      while (position.pixels < position.maxScrollExtent) {
        position.jumpTo(
          (position.pixels + 300).clamp(0, position.maxScrollExtent),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: location);
      }
      expect(tester.takeException(), isNull, reason: location);
    }

    await scrollThrough('/settings');
    for (final location in [
      '/settings/energy',
      '/settings/maintenance',
      '/settings/labor',
      '/settings/production',
      '/settings/channels',
      '/settings/channels/$channel',
      '/settings/channels/$channel/edit',
    ]) {
      router.go(location);
      await tester.pumpAndSettle();
      await scrollThrough(location);
    }
  });
}
