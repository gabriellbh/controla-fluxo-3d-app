import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_app.dart';
import 'auth_fakes.dart';

void main() {
  late SessionHarness h;

  setUp(() {
    h = SessionHarness();
    when(h.repository.currentSession).thenReturn(null);
  });

  void signInWorks() =>
      when(() => h.repository.signIn(any(), any())).thenAnswer((_) async {
        when(h.repository.currentSession).thenReturn(anaSession);
      });

  void signInFails(AppErrorCode code) =>
      when(() => h.repository.signIn(any(), any())).thenThrow(AppError(code));

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(CfField, label),
    matching: find.byType(TextField),
  );

  String typed(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> submit(
    WidgetTester tester, {
    String email = ' ana@example.test ',
    String password = ' segredo ',
  }) async {
    await tester.enterText(field('E-mail'), email);
    await tester.enterText(field('Senha'), password);
    await tester.tap(find.widgetWithText(CfButton, 'Entrar'));
    await tester.pump();
  }

  testWidgets('RF-M002-01: tem os textos e a ordem do design', (tester) async {
    await pumpApp(tester, h);
    final texts = [
      'Controla Fluxo 3D',
      'Entre com a conta do sistema web.',
      'E-mail',
      'Senha',
      'Entrar',
      'Esqueceu a senha? Fale com o administrador.',
    ];
    var last = -1.0;
    for (final text in texts) {
      final top = tester.getTopLeft(find.text(text)).dy;
      expect(top, greaterThan(last), reason: text);
      last = top;
    }
  });

  testWidgets('RF-M002-01: "Mostrar" e "Ocultar" a senha, com gerenciador', (
    tester,
  ) async {
    await pumpApp(tester, h);
    TextField password() => tester.widget<TextField>(field('Senha'));
    expect(password().obscureText, isTrue);
    await tester.tap(find.text('Mostrar'));
    await tester.pump();
    expect(password().obscureText, isFalse);
    await tester.tap(find.text('Ocultar'));
    await tester.pump();
    expect(password().obscureText, isTrue);

    expect(password().autofillHints, [AutofillHints.password]);
    expect(tester.widget<TextField>(field('E-mail')).autofillHints, [
      AutofillHints.username,
    ]);
  });

  testWidgets('RF-M002-01: valida sem chamar o servidor', (tester) async {
    await pumpApp(tester, h);
    await submit(tester, email: 'ana', password: '');
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(find.text('Informe a senha.'), findsOneWidget);
    verifyNever(() => h.repository.signIn(any(), any()));
  });

  testWidgets('RF-M002-02: entra, sem os espaços do e-mail e com a senha '
      'como foi digitada', (tester) async {
    signInWorks();
    await pumpApp(tester, h);
    await submit(tester);
    await tester.pumpAndSettle();
    verify(() => h.repository.signIn('ana@example.test', ' segredo '))
        .called(1);
    expect(h.cubit.state, const SessionSignedIn(ana));
  });

  testWidgets('RF-M002-01: enviando, o botão fica bloqueado e não há envio '
      'duplo', (tester) async {
    final pending = Completer<void>();
    when(() => h.repository.signIn(any(), any()))
        .thenAnswer((_) => pending.future);
    await pumpApp(tester, h);
    await submit(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(
            find.descendant(
              of: find.byType(CfButton),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    verify(() => h.repository.signIn(any(), any())).called(1);
    pending.completeError(const AppError(AppErrorCode.unknown));
    await tester.pumpAndSettle();
  });

  for (final (code, message) in [
    (AppErrorCode.invalidCredentials, 'E-mail ou senha inválidos.'),
    (
      AppErrorCode.rateLimited,
      'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
    ),
    (AppErrorCode.unavailable, 'Não foi possível conectar ao banco de dados.'),
  ]) {
    testWidgets('CA-M002-02: ${code.name} aparece acima dos campos e mantém o '
        'digitado', (tester) async {
      signInFails(code);
      await pumpApp(tester, h);
      await submit(tester);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text(message)).dy,
        lessThan(tester.getTopLeft(field('E-mail')).dy),
      );
      expect(typed(tester, 'E-mail'), ' ana@example.test ');
      expect(typed(tester, 'Senha'), ' segredo ');
      // RNF-M002-02: anunciado pelo leitor de tela.
      expect(
        tester.getSemantics(find.text(message)),
        isSemantics(isLiveRegion: true),
      );
    });
  }

  testWidgets('RF-M002-02: sem perfil ativo, sai e mostra o mesmo erro', (
    tester,
  ) async {
    signInWorks();
    h.profile(null);
    await pumpApp(tester, h);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    expect(find.textContaining('encerrado'), findsNothing);
    verify(h.repository.signOut).called(1);
    expect(h.cubit.state, const SessionSignedOut());
  });

  testWidgets('RF-M002-02: sem conferir o perfil, não entra', (tester) async {
    signInWorks();
    h.offline();
    await pumpApp(tester, h);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível conectar ao banco de dados.'),
      findsOneWidget,
    );
    verify(h.repository.signOut).called(1);
    expect(h.cubit.state, const SessionSignedOut());
  });

  testWidgets('CA-M002-03: mostra o aviso de acesso encerrado, até tentar '
      'entrar', (tester) async {
    when(h.repository.currentSession).thenReturn(anaSession);
    h.profile(null);
    await pumpApp(tester, h);
    const notice = 'Seu acesso foi encerrado. Fale com o administrador.';
    expect(find.text(notice), findsOneWidget);

    when(h.repository.currentSession).thenReturn(null);
    signInFails(AppErrorCode.invalidCredentials);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.text(notice), findsNothing);
  });

  testWidgets('RF-M002-01: em 360 px com fonte em 200%, sem cortar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    signInFails(AppErrorCode.rateLimited);
    await pumpApp(tester, h);
    await tester.ensureVisible(find.widgetWithText(CfButton, 'Entrar'));
    await submit(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
