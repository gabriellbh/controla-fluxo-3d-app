import 'dart:async';
import 'dart:io';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/log.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _secret = 'relation "x" violates user@example.com';

PostgrestException _db(String code) =>
    PostgrestException(message: _secret, code: code);
AuthException _auth(String code) =>
    AuthApiException(_secret, statusCode: '400', code: code);
StorageException _storage(String error) =>
    StorageException(_secret, error: error, statusCode: '400');

AppErrorCode _code(Object cause, [Operation op = Operation.read]) =>
    mapSupabaseError(cause, op: op).code;

void main() {
  // Uma linha por origem da §5 da spec.
  final cases = <(AppErrorCode, Object, Operation)>[
    (AppErrorCode.unavailable, TimeoutException(_secret), Operation.read),
    (AppErrorCode.unavailable, http.ClientException(_secret), Operation.read),
    (AppErrorCode.unavailable, _db('500'), Operation.read),
    (AppErrorCode.unavailable, _db('503'), Operation.write),
    (AppErrorCode.unavailable, _db('PGRST001'), Operation.read),
    (
      AppErrorCode.unavailable,
      const SocketException('Failed host lookup: x'),
      Operation.write,
    ),
    (
      AppErrorCode.unavailable,
      const SocketException('x', osError: OSError('refused', 111)),
      Operation.delete,
    ),
    (
      AppErrorCode.unavailable,
      AuthRetryableFetchException(
        message: 'ClientException with SocketException: Connection refused',
      ),
      Operation.write,
    ),
    (AppErrorCode.unknownResult, TimeoutException(_secret), Operation.write),
    (AppErrorCode.unknownResult, TimeoutException(_secret), Operation.delete),
    (
      AppErrorCode.unknownResult,
      http.ClientException(_secret),
      Operation.write,
    ),
    (AppErrorCode.unknownResult, _db('502'), Operation.write),
    (AppErrorCode.unknownResult, _db('504'), Operation.delete),
    (AppErrorCode.unknownResult, _db('PGRST003'), Operation.write),
    (AppErrorCode.unknownResult, _db('201'), Operation.write),
    (
      AppErrorCode.unknownResult,
      AuthRetryableFetchException(message: 'Connection reset by peer'),
      Operation.write,
    ),
    (AppErrorCode.outdatedDatabase, _db('PGRST202'), Operation.read),
    (AppErrorCode.outdatedDatabase, _db('PGRST205'), Operation.read),
    (AppErrorCode.outdatedDatabase, _db('42P01'), Operation.write),
    (AppErrorCode.conflict, _db('CF001'), Operation.write),
    (AppErrorCode.notFound, _db('CF002'), Operation.write),
    (AppErrorCode.notFound, _storage('NoSuchKey'), Operation.read),
    (AppErrorCode.duplicate, _db('23505'), Operation.write),
    (AppErrorCode.duplicate, _storage('KeyAlreadyExists'), Operation.write),
    (AppErrorCode.inUse, _db('23503'), Operation.delete),
    (AppErrorCode.missingReference, _db('23503'), Operation.write),
    (AppErrorCode.forbidden, _db('42501'), Operation.read),
    (AppErrorCode.forbidden, _storage('AccessDenied'), Operation.read),
    for (final code in ['PGRST301', 'PGRST303'])
      (AppErrorCode.sessionExpired, _db(code), Operation.read),
    for (final code in [
      'session_expired',
      'session_not_found',
      'refresh_token_not_found',
      'refresh_token_already_used',
    ])
      (AppErrorCode.sessionExpired, _auth(code), Operation.read),
    (
      AppErrorCode.sessionExpired,
      AuthSessionMissingException(),
      Operation.read,
    ),
    for (final code in [
      'invalid_credentials',
      'user_banned',
      'email_not_confirmed',
    ])
      (AppErrorCode.invalidCredentials, _auth(code), Operation.write),
    for (final code in [
      'current_password_invalid',
      'current_password_required',
    ])
      (AppErrorCode.wrongCurrentPassword, _auth(code), Operation.write),
    (AppErrorCode.weakPassword, _auth('weak_password'), Operation.write),
    (AppErrorCode.samePassword, _auth('same_password'), Operation.write),
    (
      AppErrorCode.rateLimited,
      _auth('over_request_rate_limit'),
      Operation.write,
    ),
    (AppErrorCode.rateLimited, _db('429'), Operation.read),
    (AppErrorCode.fileTooLarge, _storage('EntityTooLarge'), Operation.write),
    (
      AppErrorCode.invalidFileType,
      _storage('InvalidMimeType'),
      Operation.write,
    ),
    (AppErrorCode.unknown, _db('XX000'), Operation.read),
    (AppErrorCode.unknown, StateError(_secret), Operation.write),
  ];

  for (final (index, (code, cause, op)) in cases.indexed) {
    test('CA-M001-05: #$index ${cause.runtimeType} em ${op.name} '
        'vira ${code.name}', () {
      final error = mapSupabaseError(cause, op: op);
      expect(error.code, code);
      expect(error.cause, same(cause));
      expect(error.message, isNot(contains(_secret)));
      expect(error.toString(), isNot(contains(_secret)));
    });
  }

  test('CA-M001-05: cada código tem a mensagem da §5', () {
    expect(
      {for (final code in AppErrorCode.values) code.name: code.message},
      {
        'unavailable': 'Não foi possível conectar ao banco de dados.',
        'unknownResult':
            'Não sabemos se foi salvo. Confira antes de tentar de novo.',
        'outdatedDatabase':
            'O banco de dados precisa ser atualizado. Fale com o '
            'administrador.',
        'conflict': 'Outra pessoa alterou este registro.',
        'notFound': 'Registro não encontrado.',
        'duplicate': 'Já existe um registro com estes dados.',
        'inUse': 'O registro está em uso e não pode ser alterado.',
        'missingReference': 'Um item escolhido não existe mais.',
        'forbidden': 'Você não tem permissão para esta ação.',
        'sessionExpired': 'Sua sessão expirou. Entre novamente.',
        'invalidCredentials': 'E-mail ou senha inválidos.',
        'wrongCurrentPassword': 'A senha atual está incorreta.',
        'weakPassword': 'A senha é fraca demais. Use uma senha mais longa.',
        'samePassword': 'A nova senha deve ser diferente da atual.',
        'rateLimited':
            'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
        'fileTooLarge': 'A imagem deve ter até 2 MB.',
        'photoUpload': 'Não foi possível enviar a foto. Nada foi salvo.',
        'invalidFileType': 'Use uma imagem JPG, PNG ou WebP.',
        'dataChanged': 'Os dados mudaram durante a leitura. Tente novamente.',
        'unknown': 'Ocorreu um erro inesperado.',
      },
    );
  });

  test('CA-M001-05: um AppError passa sem ser reclassificado', () {
    const error = AppError(AppErrorCode.dataChanged);
    expect(_code(error), AppErrorCode.dataChanged);
  });

  group('log', () {
    final error = mapSupabaseError(_db('23505'), op: Operation.write);

    test('RN-M001-05: em produção, só operação e código', () {
      final lines = <String>[];
      AppLog(verbose: false, sink: lines.add).failure('save printer', error);
      expect(lines, ['save printer failed: duplicate']);
    });

    test('RN-M001-05: no desenvolvimento, inclui a causa', () {
      final lines = <String>[];
      AppLog(verbose: true, sink: lines.add).failure('save printer', error);
      expect(lines.single, contains('23505'));
    });
  });
}
