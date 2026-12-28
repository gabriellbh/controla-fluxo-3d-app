/// Cliente dos testes de contrato: só o Supabase **local** e a conta de teste.
library;

import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/infrastructure/http/timeout_client.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _config(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<SupabaseClient> contractClient() async {
  final env = _config('config/dev.json');
  final url = env['SUPABASE_URL'] as String;
  // Teste nunca toca a produção.
  expect(Uri.parse(url).host, anyOf('127.0.0.1', 'localhost'));

  final client = buildSupabaseClient(
    url: url,
    publishableKey: env['SUPABASE_PUBLISHABLE_KEY'] as String,
    httpClient: TimeoutClient(http.Client()),
  );
  final account = _config('config/contract.json');
  await client.auth.signInWithPassword(
    email: account['email'] as String,
    password: account['password'] as String,
  );
  return client;
}

Matcher throwsCode(Object code) =>
    throwsA(isA<Object>().having((e) => '$e', 'code', 'AppError($code)'));
