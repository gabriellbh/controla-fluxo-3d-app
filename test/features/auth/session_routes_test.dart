import 'package:controla_fluxo_3d/app/more/more_page.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/auth/domain/account.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/login/login_page.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_app.dart';
import 'auth_fakes.dart';

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  testWidgets('RF-M002-03: verificando, não mostra login nem dados', (
    tester,
  ) async {
    await pumpApp(tester, h, start: false);
    expect(find.text('Verificando seu acesso'), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(MorePage), findsNothing);
  });

  testWidgets('RF-M002-03: sem sessão, mostra o login', (tester) async {
    when(h.repository.currentSession).thenReturn(null);
    await pumpApp(tester, h);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MorePage), findsNothing);
  });

  testWidgets('RF-M002-09: sem sessão, qualquer rota leva ao login', (
    tester,
  ) async {
    when(h.repository.currentSession).thenReturn(null);
    final router = await pumpApp(tester, h);
    router.go('/more');
    await tester.pumpAndSettle();
    expect(find.byType(MorePage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('CA-M002-06: depois de sair, não há como voltar', (tester) async {
    final router = await pumpApp(tester, h);
    expect(find.byType(MorePage), findsOneWidget);
    await h.cubit.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MorePage, skipOffstage: false), findsNothing);
    expect(router.canPop(), isFalse);
  });

  testWidgets('CA-M002-06: outra conta recria as telas', (tester) async {
    await pumpApp(tester, h);
    final first = tester.element(find.byType(MorePage));
    h.cubit.enter(const Account(id: 'u2', email: 'bia@example.test'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(MorePage)), isNot(same(first)));
  });

  testWidgets('RF-M002-04: voltar do segundo plano confere o perfil', (
    tester,
  ) async {
    await pumpApp(tester, h);
    h.profile(null);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.accessRevoked));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('RF-M001-09: sem sessão e com o banco fora do ar, avisa e '
      'permite tentar de novo', (tester) async {
    when(h.repository.currentSession).thenReturn(null);
    await pumpApp(tester, h, connection: [AppErrorCode.unavailable, null]);
    expect(
      find.text('Não foi possível conectar ao banco de dados'),
      findsOneWidget,
    );
    expect(find.byType(LoginPage), findsNothing);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
