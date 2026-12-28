import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump.dart';

void main() {
  testWidgets('RF-M003-01: a barra mostra os itens recebidos', (tester) async {
    final tapped = <int>[];
    await pumpThemed(
      tester,
      CfNavBar(
        items: const [
          CfNavItem(icon: AppIcons.sales, label: 'Vendas'),
          CfNavItem(icon: AppIcons.more, label: 'Mais'),
        ],
        currentIndex: 0,
        onSelected: tapped.add,
      ),
    );

    expect(find.text('Vendas'), findsOneWidget);
    expect(find.text('Início'), findsNothing);
    await tester.tap(find.text('Vendas'));
    await tester.tap(find.text('Mais'));
    expect(tapped, [0, 1]);
  });

  testWidgets('RF-M003-07: a linha aceita situação junto do título', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      CfListRow(
        title: 'A1 Mini',
        titleStatus: const CfStatus(CfStatusKind.incomplete),
        subtitle: 'Bambu Lab',
        onTap: () {},
      ),
    );

    expect(
      tester.getCenter(find.text('Incompleta')).dy,
      closeTo(tester.getCenter(find.text('A1 Mini')).dy, 2),
    );
  });

  testWidgets('RNF-M003-02: o valor pode ter um texto falado próprio', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const Column(
        children: [
          CfKeyValue(
            label: 'Potência',
            value: '80 W',
            valueSemantics: '80 watts',
          ),
          CfListRow(
            title: 'PLA',
            value: r'R$ 0,1100/g',
            valueSemantics: r'R$ 0,1100 por grama',
            onTap: null,
          ),
          CfHeroValue(
            label: 'Energia',
            value: '0,440 kWh',
            valueSemantics: '0,440 quilowatt-hora',
          ),
        ],
      ),
    );

    expect(find.bySemanticsLabel(RegExp('80 watts')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('por grama')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('quilowatt-hora')), findsOneWidget);
  });

  testWidgets('RF-M003-07: resumo sem expandir não vira botão', (tester) async {
    await pumpThemed(
      tester,
      const CfSummaryBar(
        values: [CfSummaryValue(label: 'Custo', value: r'R$ 10,20')],
      ),
    );

    expect(find.byIcon(AppIcons.chevronUp), findsNothing);
    expect(
      tester.getSemantics(find.text(r'R$ 10,20')),
      isNot(isSemantics(isButton: true)),
    );
  });
}
