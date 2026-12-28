import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/open_forms.dart';
import '../../../core/session_signals.dart';
import '../domain/account.dart';
import '../domain/auth_repository.dart';
import '../domain/check_access.dart';

/// Aviso mostrado no login.
enum SessionNotice {
  expired('Sua sessão expirou. Entre novamente.'),
  accessRevoked('Seu acesso foi encerrado. Fale com o administrador.');

  const SessionNotice(this.message);

  final String message;
}

sealed class SessionState {
  const SessionState();

  /// A conta cujos dados as telas podem mostrar.
  Account? get account => null;
}

final class SessionChecking extends SessionState {
  const SessionChecking();
}

final class SessionSignedOut extends SessionState {
  const SessionSignedOut([this.notice]);

  final SessionNotice? notice;

  @override
  bool operator ==(Object other) =>
      other is SessionSignedOut && other.notice == notice;

  @override
  int get hashCode => notice.hashCode;
}

final class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.account, {this.verified = true});

  @override
  final Account account;

  /// Falso: o banco não respondeu (RN-M002-02).
  final bool verified;

  @override
  bool operator ==(Object other) =>
      other is SessionSignedIn &&
      other.account == account &&
      other.verified == verified;

  @override
  int get hashCode => Object.hash(account, verified);
}

/// Sessão expirada com formulário aberto: a tela continua, e a senha é pedida
/// sobre ela. [prompt] cresce a cada operação que volta a precisar da sessão.
final class SessionExpiredState extends SessionState {
  const SessionExpiredState(this.account, {this.prompt = 0});

  @override
  final Account account;

  final int prompt;

  @override
  bool operator ==(Object other) =>
      other is SessionExpiredState &&
      other.account == account &&
      other.prompt == prompt;

  @override
  int get hashCode => Object.hash(account, prompt);
}

/// Estado global da sessão, único no aplicativo.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._repository,
    required this._checkAccess,
    required this._signals,
    required this._forms,
    required this._clearLocalData,
  }) : super(const SessionChecking());

  final AuthRepository _repository;
  final CheckAccess _checkAccess;
  final SessionSignals _signals;
  final OpenForms _forms;
  final Future<void> Function() _clearLocalData;

  final _subscriptions = <StreamSubscription<void>>[];

  /// Muda a cada transição: uma conferência antiga não vale depois dela.
  int _generation = 0;

  Future<void> start() {
    _subscriptions.addAll([
      _repository.events.listen(
        (event) => switch (event) {
          AuthEvent.sessionEnded => _ended(),
          AuthEvent.accessRevoked => _revoke(),
        },
      ),
      _signals.onExpired.listen((_) => _ended()),
      // Fechado o formulário, não há o que segurar (RF-M002-09).
      _forms.onAllClosed.listen((_) {
        if (state is SessionExpiredState) _leave(SessionNotice.expired);
      }),
    ]);
    return _check();
  }

  /// Voltou do segundo plano (RF-M002-04). Fora de uma sessão não há o que
  /// conferir, e um login em andamento decide sozinho.
  Future<void> resumed() async {
    if (state is SessionSignedIn) await _check();
  }

  /// Login conferido.
  void enter(Account account) => _move(SessionSignedIn(account));

  /// Conta desativada, descoberta fora daqui.
  Future<void> revoke() => _revoke();

  /// Também é o "Usar outra conta": o que estava na tela é descartado.
  Future<void> signOut() => _leave();

  Future<void> _check() async {
    final generation = _generation;
    final Access access;
    try {
      access = await _checkAccess();
    } on AppError {
      // `CheckAccess` só repassa a sessão expirada.
      if (generation == _generation) await _ended();
      return;
    }
    if (generation != _generation || isClosed) return;

    switch (access) {
      case SignedOut() when state is SessionSignedIn:
        await _ended();
      case SignedOut():
        _move(const SessionSignedOut());
      case Active(:final account):
        _move(SessionSignedIn(account));
      case Unverified(:final account):
        final current = state.account;
        _move(
          SessionSignedIn(
            current?.id == account.id ? current! : account,
            verified: false,
          ),
        );
      case Revoked():
        await _revoke();
    }
  }

  Future<void> _ended() async {
    switch (state) {
      case SessionSignedIn(:final account) when _forms.hasOpen:
        _move(SessionExpiredState(account));
      case SessionExpiredState(:final account, :final prompt):
        _move(SessionExpiredState(account, prompt: prompt + 1));
      case SessionSignedIn() || SessionChecking():
        await _leave(SessionNotice.expired);
      case SessionSignedOut():
        break;
    }
  }

  Future<void> _revoke() async {
    if (state is SessionSignedOut) return;
    await _leave(SessionNotice.accessRevoked);
  }

  Future<void> _leave([SessionNotice? notice]) async {
    _generation++;
    await _repository.signOut();
    await _clearLocalData();
    _move(SessionSignedOut(notice));
  }

  void _move(SessionState next) {
    _generation++;
    if (!isClosed) emit(next);
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
