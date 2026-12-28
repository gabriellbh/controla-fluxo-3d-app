import 'package:shared_preferences/shared_preferences.dart';

import 'secure_session_storage.dart';

/// O iOS mantém o conteúdo do Keychain após desinstalar; as preferências, não.
/// Sem a marca, a instalação é nova e a sessão guardada é apagada
/// (RN-M002-04).
final class InstallGuard {
  InstallGuard(this._preferences, this._storage);

  static const marker = 'app.opened';

  final SharedPreferences _preferences;
  final SecureSessionStorage _storage;

  Future<void> run() async {
    if (_preferences.getBool(marker) ?? false) return;
    // Sem apagar, não marca: a próxima abertura tenta de novo.
    if (await _storage.clear()) await _preferences.setBool(marker, true);
  }
}
