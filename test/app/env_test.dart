import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/app/env.dart';
import 'package:flutter_test/flutter_test.dart';

const _key = 'sb_publishable_abc';

AppEnv _parse({
  String environment = 'dev',
  String url = 'http://127.0.0.1:54321',
  String key = _key,
  String? flavor = 'dev',
}) => AppEnv.parse(
  environment: environment,
  supabaseUrl: url,
  publishableKey: key,
  flavor: flavor,
);

Matcher _rejects(String variable) =>
    throwsA(isA<EnvError>().having((e) => e.variable, 'variable', variable));

void main() {
  test('RF-M001-05: aceita o desenvolvimento local', () {
    final env = _parse();
    expect(env.isProduction, isFalse);
    expect(env.supabaseUrl, 'http://127.0.0.1:54321');
    expect(env.publishableKey, _key);
  });

  test('RF-M001-05: aceita a produção com HTTPS', () {
    final env = _parse(
      environment: 'prod',
      url: 'https://abc.supabase.co',
      flavor: 'prod',
    );
    expect(env.isProduction, isTrue);
  });

  test('RF-M001-06: valor ausente', () {
    expect(() => _parse(environment: ''), _rejects('APP_ENV'));
    expect(() => _parse(url: ''), _rejects('SUPABASE_URL'));
    expect(() => _parse(key: '  '), _rejects('SUPABASE_PUBLISHABLE_KEY'));
  });

  test('RF-M001-06: ambiente desconhecido', () {
    expect(() => _parse(environment: 'staging'), _rejects('APP_ENV'));
  });

  test('CA-M001-03: chave secreta é recusada sem aparecer na mensagem', () {
    const secret = 'sb_secret_abc123';
    expect(() => _parse(key: secret), _rejects('SUPABASE_PUBLISHABLE_KEY'));
    try {
      _parse(key: secret);
    } on EnvError catch (error) {
      expect(error.toString(), isNot(contains('abc123')));
    }
  });

  test('RF-M001-07: HTTP é recusado em produção', () {
    expect(
      () => _parse(environment: 'prod', flavor: 'prod'),
      _rejects('SUPABASE_URL'),
    );
  });

  for (final url in ['abc', 'ftp://x', 'https://', 'http://']) {
    test('RF-M001-06: endereço inválido "$url"', () {
      expect(() => _parse(url: url), _rejects('SUPABASE_URL'));
    });
  }

  test('RF-M001-06: ambiente trocado em relação ao flavor', () {
    expect(() => _parse(flavor: 'prod'), _rejects('APP_ENV'));
  });

  test('RN-M001-01: o exemplo versionado não traz valor real', () {
    final example = jsonDecode(
      File('config/example.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(example['SUPABASE_PUBLISHABLE_KEY'], 'sb_publishable_...');
    expect(example.keys, containsAll(['APP_ENV', 'SUPABASE_URL', '_ajuda']));
  });
}
