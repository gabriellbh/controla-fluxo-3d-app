import 'package:controla_fluxo_3d/infrastructure/session/install_guard.dart';
import 'package:controla_fluxo_3d/infrastructure/session/secure_session_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_secure_storage.dart';

const _session = '{"access_token":"old-token"}';

void main() {
  late FakeSecureStorage secure;
  late SecureSessionStorage storage;

  Future<void> guard() async =>
      InstallGuard(await SharedPreferences.getInstance(), storage).run();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    secure = FakeSecureStorage();
    storage = SecureSessionStorage(secure);
  });

  test('RN-M002-01: grava, lê e apaga só no armazenamento seguro', () async {
    await guard();
    await storage.persistSession(_session);
    expect(await storage.hasAccessToken(), isTrue);
    expect(await storage.accessToken(), _session);
    expect(secure.values.values, [_session]);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {InstallGuard.marker});
    expect(prefs.get(InstallGuard.marker), isTrue);

    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), isFalse);
    expect(secure.values, isEmpty);
  });

  test('RN-M002-04: a primeira abertura apaga a sessão antiga', () async {
    await storage.persistSession(_session);
    await guard();
    expect(await storage.accessToken(), isNull);
    expect(secure.values, isEmpty);
  });

  test('RN-M002-04: a abertura seguinte mantém a sessão', () async {
    await guard();
    await storage.persistSession(_session);
    await guard();
    expect(await storage.accessToken(), _session);
  });

  test('RN-M002-04: se apagar falhar, não usa a sessão antiga e tenta de '
      'novo na próxima abertura', () async {
    await storage.persistSession(_session);
    secure.failDeletes = true;
    await guard();
    expect(await storage.accessToken(), isNull);
    expect(await storage.hasAccessToken(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);

    // Um login novo volta a valer.
    await storage.persistSession('new');
    expect(await storage.accessToken(), 'new');
  });

  test(
    'RN-M002-01: leitura que falha apaga o conteúdo e vira sem sessão',
    () async {
      await storage.persistSession(_session);
      secure.failReads = true;
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);
      expect(secure.values, isEmpty);
    },
  );
}
