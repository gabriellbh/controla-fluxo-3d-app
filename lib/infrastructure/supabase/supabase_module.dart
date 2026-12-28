import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../session/install_guard.dart';
import '../session/secure_session_storage.dart';

const _postgrest = PostgrestClientOptions(retryEnabled: false);

/// Cliente do aplicativo, com a sessão no armazenamento seguro e sem leitura
/// de sessão por link. Sem log do pacote, que mostraria dados da conta.
Future<SupabaseClient> startSupabase({
  required String url,
  required String publishableKey,
  required http.Client httpClient,
  required SecureSessionStorage storage,
}) async {
  await InstallGuard(await SharedPreferences.getInstance(), storage).run();
  final supabase = await Supabase.initialize(
    url: url,
    publishableKey: publishableKey,
    httpClient: httpClient,
    postgrestOptions: _postgrest,
    authOptions: FlutterAuthClientOptions(
      authFlowType: AuthFlowType.implicit,
      localStorage: storage,
      detectSessionInUri: false,
    ),
    debug: false,
  );
  return supabase.client;
}

/// Cliente sem repetição própria (quem repete leitura é o repositório, por
/// `retryRead`) e com a sessão só na memória, para os testes de contrato.
SupabaseClient buildSupabaseClient({
  required String url,
  required String publishableKey,
  required http.Client httpClient,
}) => SupabaseClient(
  url,
  publishableKey,
  httpClient: httpClient,
  postgrestOptions: _postgrest,
  authOptions: const AuthClientOptions(
    autoRefreshToken: false,
    authFlowType: AuthFlowType.implicit,
  ),
);
