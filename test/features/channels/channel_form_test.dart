import 'dart:async';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/channels/presentation/form/channel_form_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import 'channels_app.dart';
import 'channels_fakes.dart';

void main() {
  late SessionHarness h;
  late FakeChannels db;

  setUp(() {
    h = SessionHarness();
    db = FakeChannels();
  });

  Future<GoRouter> open(WidgetTester tester, [String? location]) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = await openChannels(tester, h, db);
    unawaited(router.push(location ?? '/settings/channels/new'));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.widgetWithText(CfButton, 'Salvar canal'));

  Future<void> fill(
    WidgetTester tester, {
    String commission = '14',
    String tax = '6',
    String margin = '30',
    String fee = '0',
    String packaging = '0',
  }) async {
    await type(tester, 'Nome do canal', 'Shopee');
    await type(tester, 'Comissão', commission);
    await type(tester, 'Imposto', tax);
    await type(tester, 'Margem', margin);
    await type(tester, 'Taxa fixa', fee);
    await type(tester, 'Embalagem por peça', packaging);
  }

  testWidgets('RF-M006-06: a soma muda a cada tecla', (tester) async {
    await open(tester);
    expect(find.text('0,00%'), findsOneWidget);
    await type(tester, 'Comissão', '1');
    expect(find.text('1,00%'), findsOneWidget);
    await type(tester, 'Comissão', '14');
    await type(tester, 'Imposto', '6,5');
    expect(find.text('20,50%'), findsOneWidget);
    await type(tester, 'Margem', '1,234');
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('RF-M006-06: formas explicadas e aviso das taxas', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('3 peças pagam 3 taxas.'), findsOneWidget);
    expect(find.text('3 peças no mesmo pedido pagam 1 taxa.'), findsOneWidget);
    expect(
      find.text(
        'Confira as taxas na fonte oficial do canal. Elas podem mudar.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('CA-M006-02: soma de 100% é recusada na margem', (tester) async {
    await open(tester);
    await fill(tester, commission: '50', tax: '20', margin: '30');
    await save(tester);
    const message =
        'A soma de comissão, imposto e margem deve ser menor que 100%.';
    expect(find.text(message), findsOneWidget);
    expect(db.channels, isEmpty);

    await type(tester, 'Margem', '29,99');
    expect(find.text(message), findsNothing);
    await save(tester);
    expect(db.channels.values.single.input!.targetMargin, Decimal('29.99'));
  });

  testWidgets('CA-M006-10: taxa fixa sem forma é recusada', (tester) async {
    await open(tester);
    await fill(tester, fee: '4');
    await save(tester);
    expect(find.text('Escolha como a taxa fixa é cobrada.'), findsOneWidget);
    expect(db.writes, 0);

    await tapOn(tester, find.text('Por pedido'));
    expect(find.text('Escolha como a taxa fixa é cobrada.'), findsNothing);
    await save(tester);
    expect(
      db.channels.values.single.input!.fixedFeeBasis,
      FixedFeeBasis.perOrder,
    );
  });

  testWidgets('CA-M006-10: taxa zero sem forma é aceita', (tester) async {
    await open(tester);
    await fill(tester);
    await save(tester);
    expect(db.channels.values.single.input!.fixedFeeBasis, isNull);
    expect(find.text('Canal salvo.'), findsOneWidget);
  });

  testWidgets('RF-M006-06: vazio pede preenchimento e nada vem marcado', (
    tester,
  ) async {
    await open(tester);
    await save(tester);
    // Nome, três percentuais, taxa e embalagem.
    expect(find.text('Preencha este campo.'), findsNWidgets(6));
    expect(
      tester
          .widgetList<CfOptionCard>(find.byType(CfOptionCard))
          .any((card) => card.selected),
      isFalse,
    );
  });

  testWidgets('RN-006-06: nome repetido aparece no campo', (tester) async {
    db.add(channelInput('Shopee'));
    await open(tester);
    await fill(tester);
    await save(tester);
    expect(find.text(AppErrorCode.duplicate.message), findsOneWidget);
  });

  testWidgets('CA-M006-04: canal não configurado avisa e abre na comissão', (
    tester,
  ) async {
    final id = db.addBlank('Loja própria');
    await open(tester, '/settings/channels/$id/edit?focus=commission');
    expect(
      find.text(
        'Este canal ainda não foi configurado. Digite 0 no que não se aplica.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(fieldNamed('Comissão')).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets('CA-M003-03: conflito pede para recarregar', (tester) async {
    final id = db.add(channelInput('Shopee'));
    await open(tester, '/settings/channels/$id/edit');
    await db.update((id: id, version: 1), channelInput('Shopee', tax: '7'));
    await type(tester, 'Imposto', '8');
    await save(tester);
    await tapOn(tester, find.text('Recarregar'));
    expect(
      tester.widget<TextField>(fieldNamed('Imposto')).controller!.text,
      '7',
    );
  });

  testWidgets('RF-M006-06: no iOS o formulário abre sem estouro em 360 px', (
    tester,
  ) async {
    await open(tester);
    tester.view.physicalSize = const Size(360, 1600);
    await tester.pumpAndSettle();
    await tapOn(tester, fieldNamed('Comissão'));
    expect(find.byType(ChannelFormPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
