import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('RF-M006-05: configurado, sem taxas, não configurado e padrão', (
    tester,
  ) async {
    db
      ..add(channelInput('Shopee'), isDefault: true)
      ..add(
        channelInput(
          'WhatsApp',
          commission: '0',
          tax: '0',
          fee: '0',
          basis: null,
        ),
      )
      ..addBlank('Loja própria');
    await openChannels(tester, h, db);

    expect(find.text('14,00% + 6,00%'), findsOneWidget);
    expect(
      find.text('R\$\u00a04,00 por pedido · margem 30,00%'),
      findsOneWidget,
    );
    expect(find.text('Padrão'), findsOneWidget);
    expect(find.text('Sem taxas'), findsOneWidget);
    expect(find.text('Margem 30,00%'), findsOneWidget);
    expect(find.text('Não configurado'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(
      find.text('Informe as taxas para usar em simulações e vendas'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M006-05: busca por nome e filtro de situação', (
    tester,
  ) async {
    db
      ..add(channelInput('Shopee'))
      ..add(channelInput('Antigo'), archived: true);
    await openChannels(tester, h, db);
    expect(find.text('Antigo'), findsNothing);

    await tapOn(tester, find.text('Filtros'));
    await tapOn(tester, find.text('Todos'));
    await tapOn(tester, find.text('Ver canais'));
    expect(find.text('Antigo'), findsOneWidget);
    expect(find.text('Arquivado'), findsOneWidget);
    expect(db.lastQuery!.filters.status, ChannelStatus.all);

    await tester.enterText(find.byType(EditableText), 'shop');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Antigo'), findsNothing);
    expect(find.text('Shopee'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'nada');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum canal com esses filtros'), findsOneWidget);
  });

  testWidgets('RF-M006-05: sem canal ativo oferece criar', (tester) async {
    await openChannels(tester, h, db);
    expect(find.text('Nenhum canal ativo'), findsOneWidget);
    expect(find.text('Novo canal'), findsOneWidget);
  });

  testWidgets('RF-M006-05: erro com nova tentativa', (tester) async {
    db
      ..add(channelInput('Shopee'))
      ..failRead = AppErrorCode.unavailable;
    await openChannels(tester, h, db);
    expect(find.text('Não foi possível carregar os canais'), findsOneWidget);

    db.failRead = null;
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Shopee'), findsOneWidget);
  });
}
