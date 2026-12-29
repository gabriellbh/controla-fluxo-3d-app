import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_error.dart';
import '../../core/errors/error_mapper.dart';

export '../../core/errors/error_mapper.dart' show Operation;

/// Traduz as exceções do cliente Supabase para os erros do aplicativo.
AppError mapSupabaseError(Object cause, {required Operation op}) =>
    mapError(_neutral(cause), op: op);

final _httpStatus = RegExp(r'^\d{3}$');

Object _neutral(Object cause) => switch (cause) {
  // Sem corpo de erro, o PostgREST devolve o status HTTP no lugar do código.
  PostgrestException(:final code?) when _httpStatus.hasMatch(code) =>
    RemoteFailure(cause, status: int.parse(code)),
  PostgrestException(:final code) => RemoteFailure(cause, code: code),
  AuthSessionMissingException() => RemoteFailure(
    cause,
    code: 'session_expired',
  ),
  // Sem status, a falha foi de rede: o texto traz a causa original.
  AuthRetryableFetchException(statusCode: null, :final message) =>
    NetworkFailure(cause, message),
  AuthException(:final code, :final statusCode) => RemoteFailure(
    cause,
    code: code,
    status: int.tryParse(statusCode ?? ''),
  ),
  final StorageException storage => _storage(storage),
  _ => cause,
};

/// Os status do Storage, no nome que o mapeamento conhece (PM5).
const _storageCodes = {
  404: 'NoSuchKey',
  409: 'KeyAlreadyExists',
  413: 'EntityTooLarge',
  415: 'InvalidMimeType',
};

RemoteFailure _storage(StorageException cause) {
  var status = int.tryParse(cause.statusCode ?? '');
  // No `download`, o status HTTP é 400 e o real vem no corpo, não lido.
  if (cause.error == null && cause.message.startsWith('{')) {
    try {
      final body = jsonDecode(cause.message);
      if (body is Map) {
        status = int.tryParse('${body['statusCode']}') ?? status;
      }
    } on FormatException {
      // Fica o status HTTP.
    }
  }
  return RemoteFailure(
    cause,
    code: _storageCodes[status] ?? cause.error,
    status: status,
  );
}
