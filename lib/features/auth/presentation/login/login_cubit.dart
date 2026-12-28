import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/account.dart';
import '../../domain/auth_repository.dart';
import '../../domain/check_access.dart';
import '../../domain/password_rules.dart';

final class LoginState {
  const LoginState({
    this.busy = false,
    this.attempted = false,
    this.emailError,
    this.passwordError,
    this.failure,
  });

  final bool busy;

  /// Já houve um envio: o aviso de sessão dá lugar ao resultado.
  final bool attempted;
  final String? emailError;
  final String? passwordError;
  final String? failure;
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({
    required this._repository,
    required this._checkAccess,
    required this._onEntered,
  }) : super(const LoginState());

  final AuthRepository _repository;
  final CheckAccess _checkAccess;
  final void Function(Account) _onEntered;

  /// Entrar só vale com o perfil conferido (RF-M002-02). [onSuccess] roda
  /// antes de a tela sair, para o gerenciador de senha guardar.
  Future<void> submit(
    String email,
    String password, {
    void Function()? onSuccess,
  }) async {
    if (state.busy) return;
    final emailMessage = emailError(email);
    final passwordMessage = loginPasswordError(password);
    if (emailMessage != null || passwordMessage != null) {
      emit(
        LoginState(
          attempted: true,
          emailError: emailMessage,
          passwordError: passwordMessage,
        ),
      );
      return;
    }

    emit(const LoginState(busy: true, attempted: true));
    final Access access;
    try {
      await _repository.signIn(email.trim(), password);
      access = await _checkAccess();
    } on AppError catch (error) {
      await _refuse(error.code);
      return;
    }
    switch (access) {
      case Active(:final account):
        onSuccess?.call();
        _onEntered(account);
      case Unverified():
        await _refuse(AppErrorCode.unavailable);
      // Sem perfil, o erro é o mesmo de senha errada (RN-002-05).
      case Revoked() || SignedOut():
        await _refuse(AppErrorCode.invalidCredentials);
    }
  }

  Future<void> _refuse(AppErrorCode code) async {
    await _repository.signOut();
    if (!isClosed) {
      emit(LoginState(attempted: true, failure: code.message));
    }
  }
}
