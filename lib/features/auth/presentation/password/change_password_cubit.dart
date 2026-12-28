import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../domain/auth_repository.dart';
import '../../domain/password_rules.dart';

const _unknownResult =
    'Não sabemos se a senha foi trocada. Saia e entre com a nova para '
    'conferir.';

final class ChangePasswordState {
  const ChangePasswordState({
    this.busy = false,
    this.done = false,
    this.currentError,
    this.nextError,
    this.confirmationError,
    this.failure,
  });

  final bool busy;
  final bool done;
  final String? currentError;
  final String? nextError;
  final String? confirmationError;

  /// Falha que não é de um campo.
  final String? failure;
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit(this._repository) : super(const ChangePasswordState());

  final AuthRepository _repository;

  Future<void> submit({
    required String current,
    required String next,
    required String confirmation,
  }) async {
    if (state.busy) return;
    final currentMessage = currentPasswordError(current);
    final nextMessage = newPasswordError(next, current: current);
    final confirmationMessage = confirmationError(confirmation, next: next);
    if (currentMessage != null ||
        nextMessage != null ||
        confirmationMessage != null) {
      emit(
        ChangePasswordState(
          currentError: currentMessage,
          nextError: nextMessage,
          confirmationError: confirmationMessage,
        ),
      );
      return;
    }

    emit(const ChangePasswordState(busy: true));
    var result = const ChangePasswordState(done: true);
    try {
      await _repository.changePassword(current, next);
    } on AppError catch (error) {
      result = switch (error.code) {
        AppErrorCode.wrongCurrentPassword => ChangePasswordState(
          currentError: error.message,
        ),
        AppErrorCode.samePassword || AppErrorCode.weakPassword =>
          ChangePasswordState(nextError: error.message),
        // A folha de sessão expirada cuida disto.
        AppErrorCode.sessionExpired => const ChangePasswordState(),
        AppErrorCode.unknownResult => const ChangePasswordState(
          failure: _unknownResult,
        ),
        _ => ChangePasswordState(failure: error.message),
      };
    }
    if (!isClosed) emit(result);
  }
}
