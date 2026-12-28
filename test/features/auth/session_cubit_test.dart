import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/open_forms.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_fakes.dart';

void main() {
  late SessionHarness h;

  setUp(() => h = SessionHarness());
  tearDown(() => h.dispose());

  const signedIn = SessionSignedIn(ana);

  test('RF-M002-03: começa verificando', () {
    expect(h.cubit.state, const SessionChecking());
  });

  test('RF-M002-03: com sessão e perfil, entra', () async {
    await h.start();
    expect(h.cubit.state, signedIn);
  });

  test('RF-M002-03: sem sessão, vai ao login sem aviso', () async {
    when(h.repository.currentSession).thenReturn(null);
    await h.start();
    expect(h.cubit.state, const SessionSignedOut());
  });

  test('CA-M002-04: sem rede na abertura, entra sem conferir', () async {
    h.offline();
    await h.start();
    expect(h.cubit.state, const SessionSignedIn(anaSession, verified: false));
    verifyNever(h.repository.signOut);
    expect(h.cleared, 0);
  });

  test(
    'RN-M002-02: falha de rede ao voltar mantém a sessão e o nome',
    () async {
      await h.start();
      h.offline();
      await h.cubit.resumed();
      expect(h.cubit.state, const SessionSignedIn(ana, verified: false));
      verifyNever(h.repository.signOut);
    },
  );

  test('RF-M002-04: ao voltar com rede, atualiza o nome', () async {
    h.offline();
    await h.start();
    h.profile('Ana');
    await h.cubit.resumed();
    expect(h.cubit.state, signedIn);
  });

  test('CA-M002-03: perfil ausente ao voltar sai e avisa', () async {
    await h.start();
    h.profile(null);
    await h.cubit.resumed();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.accessRevoked));
    verify(h.repository.signOut).called(1);
    expect(h.cleared, 1);
  });

  test('CA-M002-03: renovação recusada por banimento avisa o mesmo', () async {
    await h.start();
    h.events.add(AuthEvent.accessRevoked);
    await pumpEventQueue();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.accessRevoked));
    expect(h.cleared, 1);
  });

  test('RF-M002-04: voltar ao aplicativo no login não confere nada', () async {
    when(h.repository.currentSession).thenReturn(null);
    await h.start();
    // Um login em andamento já criou a sessão.
    when(h.repository.currentSession).thenReturn(anaSession);
    await h.cubit.resumed();
    expect(h.cubit.state, const SessionSignedOut());
    verifyNever(() => h.repository.findProfile(any()));
  });

  test('RF-M002-09: sessão expirada sem formulário vai ao login', () async {
    await h.start();
    h.events.add(AuthEvent.sessionEnded);
    await pumpEventQueue();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.expired));
    expect(h.cleared, 1);
  });

  test('RF-M002-09: expirada já na abertura vai ao login com aviso', () async {
    h.events.add(AuthEvent.sessionEnded);
    when(h.repository.currentSession).thenReturn(null);
    await h.start();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.expired));
  });

  test('RF-M002-07: com formulário aberto, mantém tudo e pede a senha, de '
      'novo a cada operação', () async {
    await h.start();
    h.forms.register(isDirty: () => true);
    h.signals.expired();
    await pumpEventQueue();
    expect(h.cubit.state, const SessionExpiredState(ana));
    h.signals.expired();
    await pumpEventQueue();
    expect(h.cubit.state, const SessionExpiredState(ana, prompt: 1));
    expect(h.cleared, 0);
  });

  test('RF-M002-07: formulário fechado não segura a sessão', () async {
    await h.start();
    h.forms.register(isDirty: () => true).close();
    h.signals.expired();
    await pumpEventQueue();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.expired));
  });

  test('RF-M002-08: sair limpa os dados e não precisa de rede', () async {
    await h.start();
    h.offline();
    await h.cubit.signOut();
    expect(h.cubit.state, const SessionSignedOut());
    verify(h.repository.signOut).called(1);
    expect(h.cleared, 1);
  });

  test('RN-M002-03: resposta atrasada do perfil não desfaz a saída', () async {
    await h.start();
    final answer = Completer<String?>();
    when(() => h.repository.findProfile(any()))
        .thenAnswer((_) => answer.future);
    final resumed = h.cubit.resumed();
    await h.cubit.signOut();
    answer.complete('Ana');
    await resumed;
    expect(h.cubit.state, const SessionSignedOut());
  });

  test('RF-M002-09: perfil recusado como expirado encerra', () async {
    when(() => h.repository.findProfile(any()))
        .thenThrow(const AppError(AppErrorCode.sessionExpired));
    await h.start();
    expect(h.cubit.state, const SessionSignedOut(SessionNotice.expired));
  });

  test('RF-M002-05: OpenForms informa se algo foi alterado', () {
    final forms = OpenForms();
    var dirty = false;
    final handle = forms.register(isDirty: () => dirty);
    expect(forms.hasDirty, isFalse);
    dirty = true;
    expect(forms.hasDirty, isTrue);
    handle.close();
    expect(forms.hasOpen, isFalse);
  });
}
