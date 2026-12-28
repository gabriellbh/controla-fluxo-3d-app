// Confere `config/<ambiente>.json` antes do build (RF-M001-06).
// Uso: dart run tool/check_env.dart <dev|prod>
import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/app/env.dart';

void main(List<String> args) {
  final environment = args.singleOrNull;
  if (environment != 'dev' && environment != 'prod') {
    _fail('Uso: dart run tool/check_env.dart <dev|prod>');
  }
  final file = File('config/$environment.json');
  if (!file.existsSync()) {
    _fail('Falta ${file.path}. Copie config/example.json e preencha.');
  }

  final text = file.readAsStringSync();
  // O arquivo inteiro vai para o pacote: nenhum campo pode levar segredo.
  if (RegExp(r'sb_secret_|postgres(ql)?://').hasMatch(text)) {
    _fail(
      '${file.path}: há uma chave secreta ou conexão do banco. Remova antes '
      'de gerar o aplicativo.',
    );
  }

  Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    _fail('${file.path}: o arquivo não é um JSON válido.');
  }
  if (json is! Map<String, Object?>) {
    _fail('${file.path}: o arquivo não é um objeto JSON.');
  }
  String value(String key) => '${json is Map ? json[key] ?? '' : ''}';

  try {
    AppEnv.parse(
      environment: value('APP_ENV'),
      supabaseUrl: value('SUPABASE_URL'),
      publishableKey: value('SUPABASE_PUBLISHABLE_KEY'),
      flavor: environment,
    );
  } on EnvError catch (error) {
    _fail('${file.path}: $error.');
  }
}

Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}
