import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump.dart';

void main() {
  testWidgets('RF-M003-11: o botão de filtros conta os ativos', (tester) async {
    await pumpThemed(tester, CfFilterButton(count: 0, onTap: () {}));
    expect(find.text('Filtros'), findsOneWidget);

    await pumpThemed(tester, CfFilterButton(count: 2, onTap: () {}));
    expect(find.text('Filtros: 2'), findsOneWidget);
  });

  testWidgets('RNF-M003-02: o título da aba é cabeçalho', (tester) async {
    await pumpThemed(tester, const CfTabHeader(title: 'Mais'));

    expect(tester.getSemantics(find.text('Mais')), isSemantics(isHeader: true));
  });

  testWidgets('RF-M003-16: data vazia e data com limpar', (tester) async {
    var cleared = 0;
    var picked = 0;
    await pumpThemed(
      tester,
      CfDateField(label: 'Data', value: null, onPick: () => picked++),
    );
    expect(find.byTooltip('Limpar data'), findsNothing);
    await tester.tap(find.text('Escolher'));

    await pumpThemed(
      tester,
      CfDateField(
        label: 'Data',
        value: '23/12/2026',
        onPick: () {},
        onClear: () => cleared++,
        error: 'Informe a data.',
      ),
    );
    expect(find.text('Informe a data.'), findsOneWidget);
    await tester.tap(find.byTooltip('Limpar data'));
    expect((picked, cleared), (1, 1));
  });

  testWidgets('RF-M003-16: duração tem horas e minutos com rótulo', (
    tester,
  ) async {
    final hours = TextEditingController();
    final minutes = TextEditingController();
    addTearDown(hours.dispose);
    addTearDown(minutes.dispose);
    await pumpThemed(
      tester,
      CfDurationField(
        label: 'Tempo de impressão',
        hours: hours,
        minutes: minutes,
        error: 'Use minutos de 0 a 59.',
      ),
    );

    expect(find.text('Tempo de impressão'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Tempo de impressão, horas')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Tempo de impressão, minutos')),
      findsOneWidget,
    );
    expect(find.text('Use minutos de 0 a 59.'), findsOneWidget);
  });

  testWidgets('RF-M003-03: a confirmação devolve a escolha', (tester) async {
    final answers = <bool>[];
    await pumpThemed(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => answers.add(
            await showCfConfirm(
              context,
              title: 'Sair sem salvar?',
              message: 'O que você digitou será perdido.',
              confirmLabel: 'Descartar e sair',
              cancelLabel: 'Continuar editando',
              kind: CfConfirmKind.discard,
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    );

    for (final label in ['Continuar editando', 'Descartar e sair', null]) {
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      if (label == null) {
        await tester.tapAt(const Offset(2, 2));
      } else {
        await tester.tap(find.text(label));
      }
      await tester.pumpAndSettle();
    }

    expect(answers, [false, true, false]);
  });

  testWidgets('RNF-M003-03: o menu de ações devolve a escolhida', (
    tester,
  ) async {
    String? chosen;
    await pumpThemed(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => chosen = await showCfActionSheet<String>(
            context,
            title: 'Impressora',
            actions: const [
              CfAction(value: 'edit', label: 'Editar', icon: AppIcons.adjusted),
              CfAction(
                value: 'delete',
                label: 'Excluir',
                icon: AppIcons.cancelled,
                danger: true,
              ),
            ],
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(chosen, 'delete');
  });
}
