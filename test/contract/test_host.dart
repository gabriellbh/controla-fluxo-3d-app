import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Teste nunca toca a produção: só o Supabase local ou o projeto de teste
/// declarado em `SUPABASE_TEST_URL`.
void expectTestSupabase(String url) {
  final test = Uri.tryParse(Platform.environment['SUPABASE_TEST_URL'] ?? '');
  final hosts = ['127.0.0.1', 'localhost'];
  if (test != null && test.host.isNotEmpty) hosts.add(test.host);
  expect(Uri.parse(url).host, isIn(hosts));
}
