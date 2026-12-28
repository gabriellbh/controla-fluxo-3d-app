import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/auth/data/auth_repository_impl.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/revocation_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_fakes.dart';

Matcher _fails(AppErrorCode code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late MockAuthDatasource source;
  late RevocationDetector detector;
  late StreamController<AuthState> changes;
  late AuthRepositoryImpl repository;
  late SessionSignals signals;
  var banned = false;

  setUp(() {
    banned = false;
    source = MockAuthDatasource();
    detector = RevocationDetector(
      MockClient(
        (_) async => banned
            ? http.Response('{"error_code":"user_banned"}', 400)
            : http.Response('{}', 200),
      ),
    );
    changes = StreamController<AuthState>.broadcast();
    when(() => source.changes).thenAnswer((_) => changes.stream);
    when(source.currentSession).thenReturn(anaSession);
    signals = SessionSignals();
    repository = AuthRepositoryImpl(source, detector, signals);
  });

  tearDown(() => changes.close());

  Future<void> refresh([String grant = 'refresh_token']) =>
      detector.post(Uri.parse('http://x/auth/v1/token?grant_type=$grant'));

  test('RF-M002-02: perfil devolve o nome, ou nulo sem acesso', () async {
    when(() => source.findProfile('u1')).thenAnswer((_) async => {'name': 'A'});
    expect(await repository.findProfile('u1'), 'A');
    when(() => source.findProfile('u1')).thenAnswer((_) async => null);
    expect(await repository.findProfile('u1'), isNull);
  });

  test('RF-M002-09: sessão removida durante a consulta é expirada, e não '
      'acesso encerrado', () async {
    when(() => source.findProfile('u1')).thenAnswer((_) async {
      when(source.currentSession).thenReturn(null);
      return null;
    });
    await expectLater(
      repository.findProfile('u1'),
      _fails(AppErrorCode.sessionExpired),
    );
  });

  test(
    'CA-M002-03: sessão removida por usuário banido é acesso encerrado',
    () async {
      banned = true;
      when(() => source.findProfile('u1')).thenAnswer((_) async {
        await refresh();
        when(source.currentSession).thenReturn(null);
        return null;
      });
      expect(await repository.findProfile('u1'), isNull);
    },
  );

  test('CA-M002-04: sem rede, o perfil falha como indisponível', () async {
    when(() => source.findProfile('u1'))
        .thenThrow(http.ClientException('Failed host lookup'));
    await expectLater(
      repository.findProfile('u1'),
      _fails(AppErrorCode.unavailable),
    );
  });

  test('CA-M002-02: recusa e banimento dão o mesmo erro', () async {
    for (final code in ['invalid_credentials', 'user_banned']) {
      when(() => source.signIn(any(), any()))
          .thenThrow(AuthApiException('no', code: code, statusCode: '400'));
      await expectLater(
        repository.signIn('a@b.co', 'x'),
        _fails(AppErrorCode.invalidCredentials),
      );
    }
  });

  test(
    'RF-M002-06: troca sem resposta é resultado desconhecido e não repete',
    () async {
      when(() => source.updatePassword(any(), any()))
          .thenThrow(http.ClientException('Connection reset'));
      await expectLater(
        repository.changePassword('a', 'b'),
        _fails(AppErrorCode.unknownResult),
      );
      verify(() => source.updatePassword('a', 'b')).called(1);
    },
  );

  test('RF-M002-07: operação sem sessão avisa quem cuida da sessão', () async {
    when(() => source.updatePassword(any(), any()))
        .thenThrow(AuthSessionMissingException());
    var notices = 0;
    final subscription = signals.onExpired.listen((_) => notices++);
    addTearDown(subscription.cancel);
    await expectLater(
      repository.changePassword('a', 'b'),
      _fails(AppErrorCode.sessionExpired),
    );
    await pumpEventQueue();
    expect(notices, 1);
  });

  test('RF-M002-08: sair sem rede não falha', () async {
    when(source.signOut).thenAnswer(
      (_) => Future.error(http.ClientException('Failed host lookup')),
    );
    await repository.signOut();
    verify(source.signOut).called(1);
  });

  Future<List<AuthEvent>> events(List<AuthState> states) async {
    final received = <AuthEvent>[];
    final subscription = repository.events.listen(received.add);
    states.forEach(changes.add);
    changes.addError(const AuthException('network'));
    await pumpEventQueue();
    await subscription.cancel();
    return received;
  }

  const expired = AuthState(
    AuthChangeEvent.signedOut,
    null,
    signOutReason: SignOutReason.sessionExpired,
  );

  test('RF-M002-09: só a saída involuntária vira evento', () async {
    expect(
      await events(const [
        AuthState(AuthChangeEvent.signedIn, null),
        AuthState(
          AuthChangeEvent.signedOut,
          null,
          signOutReason: SignOutReason.userInitiated,
        ),
        expired,
      ]),
      [AuthEvent.sessionEnded],
    );
  });

  test(
    'CA-M002-03: renovação recusada por banimento é acesso encerrado',
    () async {
      banned = true;
      await refresh();
      expect(await events(const [expired]), [AuthEvent.accessRevoked]);
    },
  );

  test('CA-M002-02: banimento no login não marca acesso encerrado', () async {
    banned = true;
    await refresh('password');
    expect(await events(const [expired]), [AuthEvent.sessionEnded]);
  });
}
