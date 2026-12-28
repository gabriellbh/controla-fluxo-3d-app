import 'dart:convert';

import 'package:controla_fluxo_3d/infrastructure/session/secure_session_storage.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_secure_storage.dart';

String _part(Map<String, Object> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

/// Sessão válida até 2100, para a abertura não precisar de rede.
final _session = jsonEncode({
  'access_token':
      '${_part({'alg': 'HS256'})}.${_part({'exp': 4102444800, 'sub': 'u1'})}.c2ln',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh',
  'user': {
    'id': 'u1',
    'aud': 'authenticated',
    'email': 'ana@example.test',
    'app_metadata': <String, Object>{},
    'user_metadata': <String, Object>{},
    'created_at': '2026-01-01T00:00:00Z',
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<String?> start(Map<String, Object> preferences) async {
    SharedPreferences.setMockInitialValues(preferences);
    final secure = FakeSecureStorage({SecureSessionStorage.key: _session});
    await startSupabase(
      url: 'http://127.0.0.1:54321',
      publishableKey: 'sb_publishable_test',
      httpClient: MockClient((_) async => http.Response('{}', 500)),
      storage: SecureSessionStorage(secure),
    );
    addTearDown(Supabase.instance.dispose);
    return Supabase.instance.client.auth.currentUser?.email;
  }

  test('RN-M002-04: instalação nova não reaproveita a sessão', () async {
    expect(await start({}), isNull);
  });

  test('RF-M002-03: nas aberturas seguintes a sessão volta', () async {
    expect(await start({'app.opened': true}), 'ana@example.test');
  });
}
