import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Cliente do Supabase sem repetição própria: quem repete leitura é o
/// repositório, por `retryRead`. A sessão fica só na memória até a spec 002.
SupabaseClient buildSupabaseClient({
  required String url,
  required String publishableKey,
  required http.Client httpClient,
}) => SupabaseClient(
  url,
  publishableKey,
  httpClient: httpClient,
  postgrestOptions: const PostgrestClientOptions(retryEnabled: false),
  authOptions: const AuthClientOptions(
    autoRefreshToken: false,
    authFlowType: AuthFlowType.implicit,
  ),
);
