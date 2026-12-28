import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account.dart';

/// Chamadas ao Auth e a `profiles`. As falhas saem como vieram do cliente.
class AuthDatasource {
  AuthDatasource(this._client);

  final SupabaseClient _client;

  Account? currentSession() {
    final user = _client.auth.currentSession?.user;
    return user == null ? null : Account(id: user.id, email: user.email ?? '');
  }

  Future<Map<String, dynamic>?> findProfile(String id) =>
      _client.from('profiles').select('id,name').eq('id', id).maybeSingle();

  Future<void> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// A sessão local sai antes da requisição.
  Future<void> signOut() => _client.auth.signOut();

  Future<void> updatePassword(String current, String next) => _client.auth
      .updateUser(UserAttributes(password: next, currentPassword: current));

  Stream<AuthState> get changes => _client.auth.onAuthStateChange;
}
