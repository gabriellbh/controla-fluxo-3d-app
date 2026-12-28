import 'package:controla_fluxo_3d/app/more/more_page.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/login/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_app.dart';
import 'auth_fakes.dart';

const _offline = 'Sem conexão. Os dados podem estar desatualizados.';

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  testWidgets('RF-M002-05: mostra nome, e-mail, trocar senha e sair', (
    tester,
  ) async {
    await pumpApp(tester, h);
    for (final text in [
      'Mais',
      'Ana',
      'ana@example.test',
      'Trocar senha',
      'Sair',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text(_offline), findsNothing);
  });

  testWidgets('CA-M002-04: sem rede, entra com o e-mail e a faixa de aviso', (
    tester,
  ) async {
    h.offline();
    await pumpApp(tester, h);
    expect(find.text(_offline), findsOneWidget);
    expect(find.text('ana@example.test'), findsOneWidget);
    expect(find.text('Ana'), findsNothing);

    h.profile('Ana');
    await h.cubit.resumed();
    await tester.pumpAndSettle();
    expect(find.text(_offline), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
  });

  testWidgets('CA-M002-06: sair leva ao login, sem perguntar e sem volta', (
    tester,
  ) async {
    final router = await pumpApp(tester, h);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MorePage, skipOffstage: false), findsNothing);
    expect(router.canPop(), isFalse);
    expect(await tester.binding.handlePopRoute(), isFalse);
    verify(h.repository.signOut).called(1);
    expect(h.cleared, 1);
  });

  testWidgets('RF-M002-05: com formulário alterado, sair pede confirmação', (
    tester,
  ) async {
    h.forms.register(isDirty: () => true);
    await pumpApp(tester, h);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Sair da conta?'), findsOneWidget);

    await tester.tap(find.text('Continuar na conta'));
    await tester.pumpAndSettle();
    expect(find.byType(MorePage), findsOneWidget);
    verifyNever(h.repository.signOut);

    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair e descartar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('RF-M002-05: em 360 px com fonte em 200%, sem cortar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    h.offline();
    h.forms.register(isDirty: () => true);
    await pumpApp(tester, h);
    await tester.scrollUntilVisible(find.text('Sair'), 100);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
