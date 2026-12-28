import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/presentation/detail/channel_detail_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import 'channels_app.dart';
import 'channels_fakes.dart';

const _noDefault = 'O sistema fica sem canal padrão.';

void main() {
  late SessionHarness h;
  late FakeChannels db;

  setUp(() {
    h = SessionHarness();
    db = FakeChannels();
  });

  Future<void> open(WidgetTester tester, String id) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = await openChannels(tester, h, db);
    unawaited(router.push('/settings/channels/$id'));
    await tester.pumpAndSettle();
  }

  Future<void> closeToast(WidgetTester tester) async {
    // O aviso breve cobre o fim da folha.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String action) async {
    await closeToast(tester);
    await tapOn(tester, find.byTooltip('Ações do canal'));
    await tapOn(tester, find.text(action));
  }

  Future<void> button(WidgetTester tester, String label) =>
      tapOn(tester, find.widgetWithText(CfButton, label));

  testWidgets('RF-M006-07: mostra todos os campos e a autoria', (tester) async {
    final id = db.add(channelInput('Shopee', notes: 'conferir'));
    await open(tester, id);
    for (final text in [
      'Shopee',
      '14,00%',
      '6,00%',
      '30,00%',
      'R\$\u00a04,00',
      'Por pedido',
      'R\$\u00a01,50',
      'conferir',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('Cadastrado por Ana'), findsOneWidget);
  });

  testWidgets('RF-M006-07: não configurado mostra travessão', (tester) async {
    final id = db.addBlank('Loja própria');
    await open(tester, id);
    expect(find.text('—'), findsNWidgets(6));
    expect(find.text('Não configurado'), findsOneWidget);
    await button(tester, 'Configurar canal');
    expect(find.text('Nome do canal'), findsOneWidget);
  });

  testWidgets('CA-M006-09: definir como padrão troca o único', (tester) async {
    final old = db.add(channelInput('Antigo'), isDefault: true);
    final id = db.add(channelInput('Shopee'));
    await open(tester, id);
    await menu(tester, 'Definir como padrão');

    expect(db.channels[id]!.isDefault, isTrue);
    expect(db.channels[old]!.isDefault, isFalse);
    expect(find.text('Padrão'), findsOneWidget);
    await closeToast(tester);
    await tapOn(tester, find.byTooltip('Ações do canal'));
    expect(find.text('Definir como padrão'), findsNothing);
  });

  testWidgets('CA-M006-09: arquivar o padrão avisa e deixa nenhum', (
    tester,
  ) async {
    final id = db.add(channelInput('Shopee'), isDefault: true);
    await open(tester, id);
    await menu(tester, 'Arquivar');
    expect(find.text('Arquivar Shopee?'), findsOneWidget);
    expect(
      find.textContaining(
        'Ele deixa de aparecer em novas simulações e vendas.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining(_noDefault), findsOneWidget);
    await button(tester, 'Arquivar canal');

    expect(db.channels.values.where((c) => c.isDefault), isEmpty);
    expect(db.channels[id]!.archived, isTrue);
    await closeToast(tester);
    await tapOn(tester, find.byTooltip('Ações do canal'));
    expect(find.text('Definir como padrão'), findsNothing);
    await tapOn(tester, find.text('Reativar'));
    expect(db.channels[id]!.archived, isFalse);
  });

  testWidgets('RF-M006-07: reativar com nome repetido explica', (tester) async {
    final id = db.add(channelInput('Shopee'), archived: true);
    db.add(channelInput('shopee'));
    await open(tester, id);
    await menu(tester, 'Reativar');
    expect(
      find.text(
        'Já existe um canal ativo com este nome. Renomeie um deles antes de '
        'reativar.',
      ),
      findsOneWidget,
    );
    expect(db.channels[id]!.archived, isTrue);
  });

  testWidgets('RF-M006-07: excluir o padrão avisa e volta à lista', (
    tester,
  ) async {
    final id = db.add(channelInput('Shopee'), isDefault: true);
    await open(tester, id);
    await menu(tester, 'Excluir');
    expect(
      find.textContaining('O canal não pode ser recuperado.'),
      findsOneWidget,
    );
    expect(find.textContaining(_noDefault), findsOneWidget);
    await button(tester, 'Excluir canal');

    expect(find.byType(ChannelDetailPage), findsNothing);
    expect(find.text('Canal excluído.'), findsOneWidget);
    expect(db.channels, isEmpty);
  });

  testWidgets('RF-M006-07: em uso oferece arquivar, se ativo', (tester) async {
    final id = db.add(channelInput('Shopee'));
    db.inUse.add(id);
    await open(tester, id);
    await menu(tester, 'Excluir');
    expect(find.textContaining(_noDefault), findsNothing);
    await button(tester, 'Excluir canal');

    expect(find.text('Shopee não pode ser excluído'), findsOneWidget);
    expect(
      find.text(
        'Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e o '
        'histórico continua.',
      ),
      findsOneWidget,
    );
    await button(tester, 'Arquivar canal');
    expect(db.channels[id]!.archived, isTrue);

    await menu(tester, 'Excluir');
    await button(tester, 'Excluir canal');
    expect(find.widgetWithText(CfButton, 'Arquivar canal'), findsNothing);
    await button(tester, 'Voltar');
    expect(db.channels, hasLength(1));
  });

  testWidgets('CA-M003-03: conflito avisa e relê', (tester) async {
    final id = db.add(channelInput('Shopee'));
    await open(tester, id);
    db.failWrite = AppErrorCode.conflict;
    await menu(tester, 'Definir como padrão');
    expect(find.text(AppErrorCode.conflict.message), findsOneWidget);
  });
}
