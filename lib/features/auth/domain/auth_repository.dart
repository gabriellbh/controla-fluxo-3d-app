import 'account.dart';

/// A sessão acabou sem a pessoa pedir: expirou ou o servidor a recusou.
enum AuthEvent { sessionEnded }

/// Toda falha sai como `AppError`.
abstract interface class AuthRepository {
  /// A sessão guardada, sem o nome. Não usa a rede.
  Account? currentSession();

  /// Nome do perfil ativo. Nulo: o banco respondeu, e o acesso não existe.
  Future<String?> findProfile(String id);

  Future<void> signIn(String email, String password);

  /// Encerra só a sessão deste aparelho, mesmo sem rede (RF-M002-08).
  Future<void> signOut();

  /// Gravação: nunca repete.
  Future<void> changePassword(String current, String next);

  Stream<AuthEvent> get events;
}
