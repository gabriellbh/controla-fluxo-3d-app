import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guarda a sessão no armazenamento seguro do sistema (RN-M002-01). No iOS,
/// acesso após o primeiro desbloqueio e só neste aparelho, fora do backup.
final class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage([this._storage = const FlutterSecureStorage()]);

  static const key = 'auth.session';
  static const _ios = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  );

  final FlutterSecureStorage _storage;

  /// A sessão guardada não pôde ser apagada: não vale mais nesta execução.
  bool _discarded = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    if (_discarded) return null;
    try {
      return await _storage.read(key: key, iOptions: _ios);
    } on Object {
      // Chave perdida (Android): apaga e segue como sem sessão.
      await clear();
      return null;
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    await _storage.write(key: key, value: persistSessionString, iOptions: _ios);
    _discarded = false;
  }

  @override
  Future<void> removePersistedSession() async => clear();

  /// Apaga tudo o que o aplicativo guardou. Devolve se conseguiu.
  Future<bool> clear() async {
    try {
      await _storage.deleteAll(iOptions: _ios);
      return true;
    } on Object {
      _discarded = true;
      return false;
    }
  }
}
