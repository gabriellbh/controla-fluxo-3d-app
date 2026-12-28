import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/auth/domain/check_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'auth_fakes.dart';

void main() {
  late MockAuthRepository repository;
  late CheckAccess check;

  setUp(() {
    repository = MockAuthRepository();
    check = CheckAccess(repository);
    when(repository.currentSession).thenReturn(anaSession);
  });

  test('RF-M002-02: sem sessão, signedOut, sem consultar o perfil', () async {
    when(repository.currentSession).thenReturn(null);
    expect(await check(), const SignedOut());
    verifyNever(() => repository.findProfile(any()));
  });

  test('RF-M002-02: perfil encontrado, active com o nome do banco', () async {
    when(() => repository.findProfile('u1')).thenAnswer((_) async => 'Ana');
    expect(await check(), const Active(ana));
  });

  for (final code in [
    AppErrorCode.unavailable,
    AppErrorCode.outdatedDatabase,
    AppErrorCode.unknown,
  ]) {
    test(
      'RN-M002-02: falha ${code.name} mantém a sessão, unverified',
      () async {
        when(() => repository.findProfile('u1')).thenThrow(AppError(code));
        expect(await check(), const Unverified(anaSession));
      },
    );
  }

  test('RN-M002-02: o banco respondeu sem o perfil, revoked', () async {
    when(() => repository.findProfile('u1')).thenAnswer((_) async => null);
    expect(await check(), const Revoked());
  });

  test('RF-M002-09: sessão expirada é repassada', () async {
    when(() => repository.findProfile('u1'))
        .thenThrow(const AppError(AppErrorCode.sessionExpired));
    expect(
      check.call,
      throwsA(
        isA<AppError>().having(
          (e) => e.code,
          'code',
          AppErrorCode.sessionExpired,
        ),
      ),
    );
  });
}
