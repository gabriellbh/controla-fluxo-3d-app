import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/auth/domain/account.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/login/login_page.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/password/change_password_page.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_fakes.dart';
import 'change_password_test.dart' show field, fill, openPassword, send;

const _title = 'Entre de novo para continuar';
const _expiredNotice = 'Sua sessão expirou. Entre novamente.';

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  Finder sheetField() => find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(TextField),
  );

  String typed(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> expire(WidgetTester tester) async {
    when(h.repository.currentSession).thenReturn(null);
    h.events.add(AuthEvent.sessionEnded);
    await tester.pumpAndSettle();
  }

  /// Formulário de senha preenchido e sessão expirada.
  Future<void> open(WidgetTester tester) async {
    await openPassword(tester, h);
    await fill(tester);
    await expire(tester);
  }

  void signInWorks([Account account = anaSession]) =>
      when(() => h.repository.signIn(any(), any())).thenAnswer((_) async {
        when(h.repository.currentSession).thenReturn(account);
      });

  Future<void> reauth(WidgetTester tester, String password) async {
    await tester.enterText(sheetField(), password);
    await tester.tap(find.text('Entrar e continuar'));
    await tester.pumpAndSettle();
  }

  void expectKept(WidgetTester tester) {
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(typed(tester, 'Senha atual'), 'senha-atual-1');
    expect(typed(tester, 'Nova senha'), 'senha-nova-12');
    expect(h.cleared, 0);
  }

  testWidgets('RF-M002-07: a folha tem os textos do design, sobre o '
      'formulário', (tester) async {
    await open(tester);
    for (final text in [
      _title,
      'Sua sessão expirou. O formulário continua aberto.',
      'Conta',
      'ana@example.test',
      'Entrar e continuar',
      'Usar outra conta',
      'Com outra conta, o que foi digitado é descartado.',
    ]) {
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
    expectKept(tester);
  });

  testWidgets('CA-M002-08: "Entrar e continuar" fecha a folha, mantém o '
      'digitado e não salva sozinho', (tester) async {
    signInWorks();
    await open(tester);
    await reauth(tester, 'segredo');
    verify(() => h.repository.signIn('ana@example.test', 'segredo')).called(1);
    expect(find.text(_title), findsNothing);
    expect(h.cubit.state, const SessionSignedIn(ana));
    expectKept(tester);
    verifyNever(() => h.repository.changePassword(any(), any()));
  });

  testWidgets('RF-M002-07: senha recusada mantém a folha e o formulário', (
    tester,
  ) async {
    when(() => h.repository.signIn(any(), any()))
        .thenThrow(const AppError(AppErrorCode.invalidCredentials));
    await open(tester);
    await reauth(tester, '');
    expect(find.text('Informe a senha.'), findsOneWidget);
    await reauth(tester, 'errada');
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expectKept(tester);
  });

  testWidgets('RF-M002-07: "Usar outra conta" descarta e vai ao login', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Usar outra conta'));
    await tester.pumpAndSettle();
    expect(find.text(_title), findsNothing);
    expect(find.byType(ChangePasswordPage, skipOffstage: false), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(h.cubit.state, const SessionSignedOut());
    expect(h.cleared, 1);
  });

  testWidgets('CA-M002-08: fechar a folha mantém o digitado, e a próxima '
      'operação volta a pedir a senha', (tester) async {
    when(() => h.repository.changePassword(any(), any())).thenAnswer((_) async {
      h.signals.expired();
      throw const AppError(AppErrorCode.sessionExpired);
    });
    await open(tester);
    await tester.tap(find.byType(CloseButton).last);
    await tester.pumpAndSettle();
    expect(find.text(_title), findsNothing);
    expectKept(tester);

    await send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
    expectKept(tester);
  });

  testWidgets('RF-M002-09: fechar a folha e depois o formulário leva ao '
      'login', (tester) async {
    await open(tester);
    await tester.tap(find.byType(CloseButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar e sair'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(_expiredNotice), findsOneWidget);
    expect(h.cleared, 1);
  });

  testWidgets('RF-M002-07: outra conta no mesmo e-mail descarta o conteúdo', (
    tester,
  ) async {
    signInWorks(const Account(id: 'u9', email: 'ana@example.test'));
    await open(tester);
    await reauth(tester, 'segredo');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ChangePasswordPage, skipOffstage: false), findsNothing);
  });

  testWidgets('CA-M002-03: conta desativada ao entrar de novo vai ao login '
      'com o aviso', (tester) async {
    signInWorks();
    await open(tester);
    h.profile(null);
    await reauth(tester, 'segredo');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      find.text('Seu acesso foi encerrado. Fale com o administrador.'),
      findsOneWidget,
    );
  });

  testWidgets('RF-M002-07: enviando, a folha não fecha', (tester) async {
    final pending = Completer<void>();
    when(() => h.repository.signIn(any(), any()))
        .thenAnswer((_) => pending.future);
    await open(tester);
    await tester.enterText(sheetField(), 'segredo');
    await tester.tap(find.text('Entrar e continuar'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(_title), findsOneWidget);
    pending.completeError(const AppError(AppErrorCode.unavailable));
    await tester.pumpAndSettle();
    expectKept(tester);
  });

  testWidgets('RF-M002-07: a folha cabe em 360 px com fonte em 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openPassword(tester, h);
    await expire(tester);
    await tester.ensureVisible(find.text('Usar outra conta'));
    expect(tester.takeException(), isNull);
  });
}
