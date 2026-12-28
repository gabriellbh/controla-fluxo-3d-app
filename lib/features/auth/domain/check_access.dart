import '../../../core/errors/app_error.dart';
import 'account.dart';
import 'auth_repository.dart';

sealed class Access {
  const Access();
}

final class SignedOut extends Access {
  const SignedOut();
}

final class Active extends Access {
  const Active(this.account);

  final Account account;

  @override
  bool operator ==(Object other) => other is Active && other.account == account;

  @override
  int get hashCode => account.hashCode;
}

/// Sessão válida sem resposta do banco: não encerra (RN-M002-02).
final class Unverified extends Access {
  const Unverified(this.account);

  final Account account;

  @override
  bool operator ==(Object other) =>
      other is Unverified && other.account == account;

  @override
  int get hashCode => account.hashCode;
}

final class Revoked extends Access {
  const Revoked();
}

/// Junta a sessão e o perfil. Sessão expirada sai como `AppError`.
final class CheckAccess {
  const CheckAccess(this._repository);

  final AuthRepository _repository;

  Future<Access> call() async {
    final session = _repository.currentSession();
    if (session == null) return const SignedOut();
    try {
      final name = await _repository.findProfile(session.id);
      return name == null ? const Revoked() : Active(session.withName(name));
    } on AppError catch (error) {
      if (error.code == AppErrorCode.sessionExpired) rethrow;
      return Unverified(session);
    }
  }
}
