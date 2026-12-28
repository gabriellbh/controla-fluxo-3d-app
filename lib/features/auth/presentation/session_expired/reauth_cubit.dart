import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/account.dart';
import '../../domain/auth_repository.dart';
import '../../domain/check_access.dart';
import '../../domain/password_rules.dart';

final class ReauthState {
  const ReauthState({this.busy = false, this.passwordError, this.failure});

  final bool busy;
  final String? passwordError;
  final String? failure;
}

/// Pede a senha da mesma conta, sem sair da tela (RF-M002-07).
class ReauthCubit extends Cubit<ReauthState> {
  ReauthCubit({
    required this.account,
    required this._repository,
    required this._checkAccess,
    required this._onEntered,
    required this._onRevoked,
    required this._onOtherAccount,
  }) : super(const ReauthState());

  final Account account;
  final AuthRepository _repository;
  final CheckAccess _checkAccess;
  final void Function(Account) _onEntered;
  final Future<void> Function() _onRevoked;
  final Future<void> Function() _onOtherAccount;

  Future<void> submit(String password, {void Function()? onSuccess}) async {
    if (state.busy) return;
    if (loginPasswordError(password) case final message?) {
      emit(ReauthState(passwordError: message));
      return;
    }

    emit(const ReauthState(busy: true));
    final Access access;
    try {
      await _repository.signIn(account.email, password);
      access = await _checkAccess();
    } on AppError catch (error) {
      await _refuse(error.code);
      return;
    }
    switch (access) {
      // O e-mail pode ter passado a outra conta: o conteúdo não é dela.
      case Active(account: final entered) when entered.id != account.id:
        await _onOtherAccount();
      case Active(account: final entered):
        onSuccess?.call();
        _onEntered(entered);
      case Revoked():
        await _onRevoked();
      case Unverified():
        await _refuse(AppErrorCode.unavailable);
      case SignedOut():
        await _refuse(AppErrorCode.invalidCredentials);
    }
  }

  Future<void> _refuse(AppErrorCode code) async {
    await _repository.signOut();
    if (!isClosed) emit(ReauthState(failure: code.message));
  }
}
