abstract interface class ConnectionRepository {
  /// Termina sem erro se o Supabase respondeu; senão, falha com `AppError`.
  Future<void> check();
}
