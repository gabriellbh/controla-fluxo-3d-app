import 'dart:async';

import 'package:controla_fluxo_3d/app/sample/sample_area.dart';
import 'package:controla_fluxo_3d/app/sample/sample_form_page.dart';
import 'package:controla_fluxo_3d/app/sample/sample_repository.dart';
import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:controla_fluxo_3d/shared/connection/connection_status_cubit.dart';
import 'package:controla_fluxo_3d/shared/connection/resume_refresher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/auth/auth_app.dart';
import '../../features/auth/auth_fakes.dart';

const _list = 'Sem conexão. Os dados podem estar desatualizados.';
const _form = 'Sem conexão. Para salvar, conecte o aparelho.';

Future<void> _lifecycle(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

const _leave = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const _back = [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

void main() {
  testWidgets(
    'RF-M003-19: a faixa tem um texto na tela e outro no formulário',
    (tester) async {
      final h = SessionHarness();
      final interface = StreamController<bool>();
      addTearDown(interface.close);
      final connection = ConnectionStatusCubit(
        interface: interface.stream,
        reached: const Stream.empty(),
      );
      addTearDown(connection.close);
      await pumpApp(
        tester,
        h,
        connectionStatus: connection,
        areas: [
          sampleArea(h.forms, repository: SampleRepository(RecordChanges())),
        ],
      );
      expect(find.text(_list), findsNothing);

      interface.add(false);
      await tester.pumpAndSettle();
      expect(find.text(_list), findsOneWidget);

      await tester.tap(find.text('Formulário de amostra'));
      await tester.pumpAndSettle();
      // Detalhe: o já carregado continua visível.
      expect(find.text(_list), findsOneWidget);
      expect(find.text('PLA preto'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(CfButton, 'Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CfButton, 'Editar'));
      await tester.pumpAndSettle();
      expect(find.byType(SampleFormPage), findsOneWidget);
      expect(find.text(_form), findsOneWidget);
      expect(find.text(_list), findsNothing);

      interface.add(true);
      await tester.pumpAndSettle();
      expect(find.text(_form), findsNothing);
    },
  );

  testWidgets('RF-M003-20: só atualiza depois de 30 s fora', (tester) async {
    var now = DateTime(2026, 12, 28, 10);
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ResumeRefresher(
          clock: () => now,
          child: RefreshOnResume(
            onRefresh: () => refreshes++,
            child: const Scaffold(),
          ),
        ),
      ),
    );

    for (final (away, expected) in [(29, 0), (30, 1), (120, 2)]) {
      await _lifecycle(tester, _leave);
      now = now.add(Duration(seconds: away));
      await _lifecycle(tester, _back);
      expect(refreshes, expected, reason: '$away s');
    }

    // Só perder o foco, como ao abrir a central de notificações, não conta.
    await _lifecycle(tester, [AppLifecycleState.inactive]);
    now = now.add(const Duration(minutes: 5));
    await _lifecycle(tester, [AppLifecycleState.resumed]);
    expect(refreshes, 2);
  });

  testWidgets('RF-M003-20: tela escondida não atualiza', (tester) async {
    var now = DateTime(2026, 12, 28, 10);
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ResumeRefresher(
          clock: () => now,
          child: TickerMode(
            enabled: false,
            child: RefreshOnResume(
              onRefresh: () => refreshes++,
              child: const SizedBox(),
            ),
          ),
        ),
      ),
    );

    await _lifecycle(tester, _leave);
    now = now.add(const Duration(minutes: 1));
    await _lifecycle(tester, _back);

    expect(refreshes, 0);
  });

  testWidgets('RF-M003-20: o formulário não é mexido', (tester) async {
    final h = SessionHarness();
    final repository = SampleRepository(RecordChanges());
    await pumpApp(
      tester,
      h,
      areas: [sampleArea(h.forms, repository: repository)],
    );
    await tester.tap(find.text('Formulário de amostra'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(CfButton, 'Editar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CfButton, 'Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'digitado');
    repository.changeElsewhere();

    expect(find.byType(RefreshOnResume, skipOffstage: false), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SampleFormPage),
        matching: find.byType(RefreshOnResume),
      ),
      findsNothing,
    );
    expect(find.text('digitado'), findsOneWidget);
  });
}
