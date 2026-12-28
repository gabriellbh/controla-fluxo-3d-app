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
  StorageException(:final error, :final statusCode) => RemoteFailure(
    cause,
    code: error,
    status: int.tryParse(statusCode ?? ''),
  ),
  _ => cause,
};
