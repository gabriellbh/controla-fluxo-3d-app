import 'dart:async';

import 'package:controla_fluxo_3d/app/more/more_page.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/password/change_password_page.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_app.dart';
import 'auth_fakes.dart';

const _current = 'Senha atual';
const _next = 'Nova senha';
const _again = 'Repita a nova senha';

Finder field(String label) => find.descendant(
  of: find.widgetWithText(CfField, label),
  matching: find.byType(TextField),
);

Future<void> openPassword(WidgetTester tester, SessionHarness h) async {
  await pumpApp(tester, h);
  await tester.tap(find.text('Trocar senha'));
  await tester.pumpAndSettle();
}

Future<void> fill(
  WidgetTester tester, {
  String current = 'senha-atual-1',
  String next = 'senha-nova-12',
  String? again,
}) async {
  await tester.enterText(field(_current), current);
  await tester.enterText(field(_next), next);
  await tester.enterText(field(_again), again ?? next);
}

Future<void> send(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(CfButton, 'Trocar senha'));
  await tester.pump();
}

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());

  void changeWorks() =>
      when(() => h.repository.changePassword(any(), any()))
          .thenAnswer((_) async {});

  void changeFails(AppErrorCode code) =>
      when(() => h.repository.changePassword(any(), any()))
          .thenThrow(AppError(code));

  /// A mensagem está dentro do campo com este rótulo.
  Finder under(String label, String message) => find.descendant(
    of: find.widgetWithText(CfField, label),
    matching: find.text(message),
  );

  testWidgets('RF-M002-06: tela cheia com os textos do design', (tester) async {
    await openPassword(tester, h);
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.text('Mínimo de 10 caracteres.'), findsOneWidget);
    for (final label in [_current, _next, _again]) {
      expect(tester.widget<TextField>(field(label)).obscureText, isTrue);
    }
    expect(h.forms.hasOpen, isTrue);
    expect(h.forms.hasDirty, isFalse);
  });

  testWidgets('RF-M002-06: cada validação aparece no seu campo, sem chamar o '
      'servidor', (tester) async {
    await openPassword(tester, h);
    await send(tester);
    expect(under(_current, 'A senha atual está incorreta.'), findsOneWidget);

    await fill(tester, next: '12345', again: '1234');
    await send(tester);
    expect(
      under(_next, 'Use pelo menos 10 caracteres. Faltam 5.'),
      findsOneWidget,
    );
    expect(under(_again, 'As senhas não são iguais.'), findsOneWidget);
    verifyNever(() => h.repository.changePassword(any(), any()));
  });

  for (final (code, label, message) in [
    (
      AppErrorCode.wrongCurrentPassword,
      _current,
      'A senha atual está incorreta.',
    ),
    (
      AppErrorCode.samePassword,
      _next,
      'A nova senha deve ser diferente da atual.',
    ),
    (
      AppErrorCode.weakPassword,
      _next,
      'A senha é fraca demais. Use uma senha mais longa.',
    ),
  ]) {
    testWidgets('CA-M002-05: ${code.name} aparece no campo', (tester) async {
      changeFails(code);
      await openPassword(tester, h);
      await fill(tester);
      await send(tester);
      await tester.pumpAndSettle();
      expect(under(label, message), findsOneWidget);
      expect(find.byType(ChangePasswordPage), findsOneWidget);
    });
  }

  for (final (code, message) in [
    (
      AppErrorCode.unknownResult,
      'Não sabemos se a senha foi trocada. Saia e entre com a nova para '
          'conferir.',
    ),
    (AppErrorCode.unavailable, 'Não foi possível conectar ao banco de dados.'),
  ]) {
    testWidgets('RF-M002-06: ${code.name} avisa no topo e não repete', (
      tester,
    ) async {
      changeFails(code);
      await openPassword(tester, h);
      await fill(tester);
      await send(tester);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      verify(() => h.repository.changePassword(any(), any())).called(1);
    });
  }

  testWidgets('RF-M002-06: com sucesso, volta a "Mais", avisa e continua '
      'conectado', (tester) async {
    changeWorks();
    await openPassword(tester, h);
    await fill(tester, current: ' atual ', next: ' nova-senha-1 ');
    await send(tester);
    await tester.pumpAndSettle();
    verify(() => h.repository.changePassword(' atual ', ' nova-senha-1 '))
        .called(1);
    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.byType(MorePage), findsOneWidget);
    expect(find.text('Senha trocada.'), findsOneWidget);
    expect(h.forms.hasOpen, isFalse);
    verifyNever(h.repository.signOut);
  });

  testWidgets('RF-M002-06: enviando, bloqueia o envio duplo e o fechar', (
    tester,
  ) async {
    final pending = Completer<void>();
    when(() => h.repository.changePassword(any(), any()))
        .thenAnswer((_) => pending.future);
    await openPassword(tester, h);
    await fill(tester);
    await send(tester);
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
    await tester.tap(find.byType(CloseButton));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.text('Sair sem salvar?'), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    verify(() => h.repository.changePassword(any(), any())).called(1);
  });

  testWidgets('RF-M002-06: fechar sem digitar não pergunta', (tester) async {
    await openPassword(tester, h);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(h.forms.hasOpen, isFalse);
  });

  testWidgets('RF-M002-06: fechar com campo preenchido pergunta antes', (
    tester,
  ) async {
    await openPassword(tester, h);
    await tester.enterText(field(_next), 'x');
    await tester.pump();
    expect(h.forms.hasDirty, isTrue);

    // O gesto de voltar do sistema.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    expect(find.text('O que você digitou será perdido.'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordPage), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar e sair'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.byType(MorePage), findsOneWidget);
  });

  testWidgets('RF-M002-06: em 360 px com fonte em 200%, sem cortar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openPassword(tester, h);
    await send(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
