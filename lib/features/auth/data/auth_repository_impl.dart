import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/http/retry_read.dart';
import '../../../infrastructure/supabase/revocation_detector.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/account.dart';
import '../domain/auth_repository.dart';
import 'auth_datasource.dart';

/// Quanto a saída espera o servidor: a sessão do aparelho já foi apagada.
const _signOutWait = Duration(seconds: 3);

final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._source, this._revocation, this._signals);

  final AuthDatasource _source;
  final RevocationDetector _revocation;
  final SessionSignals _signals;

  @override
  Account? currentSession() => _source.currentSession();

  @override
  Future<String?> findProfile(String id) async {
    final row = await retryRead(() => _source.findProfile(id));
    // Sem sessão, a consulta foi anônima e não diz nada sobre o acesso.
    if (_source.currentSession() == null) {
      if (_revocation.revoked) return null;
      throw const AppError(AppErrorCode.sessionExpired);
    }
    return row?['name'] as String?;
  }

  @override
  Future<void> signIn(String email, String password) async {
    _revocation.reset();
    // Entrar não grava dado: na falha de rede, é "indisponível". Não repete.
    await _guard(Operation.read, () => _source.signIn(email, password));
  }

  @override
  Future<void> signOut() async {
    try {
      await _source.signOut().timeout(_signOutWait);
    } on Object {
      // Sem rede, o servidor não é avisado; o aparelho já saiu.
    }
  }

  @override
  Future<void> changePassword(String current, String next) =>
      _guard(Operation.write, () => _source.updatePassword(current, next));

  @override
  Stream<AuthEvent> get events => _source.changes
      // As falhas de renovação por rede não encerram a sessão.
      .handleError((Object _) {})
      .where(
        (state) =>
            state.event == AuthChangeEvent.signedOut &&
            state.signOutReason != SignOutReason.userInitiated,
      )
      .map(
        (_) => _revocation.revoked
            ? AuthEvent.accessRevoked
            : AuthEvent.sessionEnded,
      );

  Future<void> _guard(Operation op, Future<void> Function() call) async {
    try {
      await call();
    } on Object catch (cause, stack) {
      final error = mapSupabaseError(cause, op: op);
      if (error.code == AppErrorCode.sessionExpired) _signals.expired();
      Error.throwWithStackTrace(error, stack);
    }
  }
}
