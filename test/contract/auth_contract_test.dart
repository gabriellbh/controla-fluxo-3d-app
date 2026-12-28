// Login, recusa, perfil e troca de senha no Supabase local (PM2).
//
// Preparo: o de test/contract/decimal_contract_test.dart. Rodar de novo
// create_test_user.sh cria contas novas.
@Tags(['contract'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/auth/data/auth_datasource.dart';
import 'package:controla_fluxo_3d/features/auth/data/auth_repository_impl.dart';
import 'package:controla_fluxo_3d/infrastructure/http/timeout_client.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/revocation_detector.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _config(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Matcher _fails(AppErrorCode code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  final account = _config('config/contract.json');
  final password = account['password'] as String;
  final clients = <SupabaseClient>[];

  (SupabaseClient, AuthRepositoryImpl) open() {
    final env = _config('config/dev.json');
    final url = env['SUPABASE_URL'] as String;
    // Teste nunca toca a produção.
    expect(Uri.parse(url).host, anyOf('127.0.0.1', 'localhost'));
    final detector = RevocationDetector(TimeoutClient(http.Client()));
    final client = buildSupabaseClient(
      url: url,
      publishableKey: env['SUPABASE_PUBLISHABLE_KEY'] as String,
      httpClient: detector,
    );
    clients.add(client);
    return (
      client,
      AuthRepositoryImpl(AuthDatasource(client), detector, SessionSignals()),
    );
  }

  tearDownAll(() async {
    for (final client in clients) {
      await client.dispose();
    }
  });

  test(
    'CA-M002-01: a mesma conta entra em dois clientes e lê o perfil',
    () async {
      final (_, app) = open();
      final (_, web) = open();
      for (final repository in [app, web]) {
        await repository.signIn(account['email'] as String, password);
        final session = repository.currentSession()!;
        expect(session.email, account['email']);
        expect(await repository.findProfile(session.id), 'Contract Test');
      }
      expect(await app.findProfile(app.currentSession()!.id), 'Contract Test');
    },
  );

  for (final (name, email, secret) in [
    ('senha errada', account['email'] as String, 'senha-errada-123'),
    ('conta inexistente', 'ninguem@example.test', password),
    ('conta desativada', account['disabledEmail'] as String, password),
  ]) {
    test('CA-M002-02: $name dá o mesmo erro', () async {
      final (_, repository) = open();
      await expectLater(
        repository.signIn(email, secret),
        _fails(AppErrorCode.invalidCredentials),
      );
      expect(repository.currentSession(), isNull);
    });
  }

  test('RF-M002-02: perfil desativado é invisível para o banco', () async {
    final (_, repository) = open();
    await repository.signIn(account['revokedEmail'] as String, password);
    expect(
      await repository.findProfile(repository.currentSession()!.id),
      isNull,
    );
  });

  test('CA-M002-05: o servidor exige a senha atual certa (PM2)', () async {
    final email = account['passwordEmail'] as String;
    const next = 'outra-senha-ção-123';
    final (client, repository) = open();
    await repository.signIn(email, password);

    await expectLater(
      repository.changePassword('senha-errada-123', next),
      _fails(AppErrorCode.wrongCurrentPassword),
    );
    // Sem a senha atual, o servidor também recusa.
    await expectLater(
      client.auth.updateUser(UserAttributes(password: next)),
      throwsA(
        isA<AuthException>().having(
          (e) => e.code,
          'code',
          'current_password_required',
        ),
      ),
    );
    await expectLater(
      repository.changePassword(password, password),
      _fails(AppErrorCode.samePassword),
    );

    await repository.changePassword(password, next);
    addTearDown(() => repository.changePassword(next, password));
    final (_, other) = open();
    await other.signIn(email, next);
    await expectLater(
      other.signIn(email, password),
      _fails(AppErrorCode.invalidCredentials),
    );
  });

  test(
    'RF-M002-08: sair apaga a sessão deste cliente e mantém a do outro',
    () async {
      final email = account['email'] as String;
      final (_, first) = open();
      final (secondClient, second) = open();
      await first.signIn(email, password);
      await second.signIn(email, password);
      await first.signOut();
      expect(first.currentSession(), isNull);
      await secondClient.auth.refreshSession();
      expect(second.currentSession(), isNotNull);
    },
  );
}
