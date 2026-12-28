import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'app_error.dart';

enum Operation { read, write, delete }

/// Resposta de erro do servidor, sem depender do pacote que a produziu.
final class RemoteFailure {
  const RemoteFailure(this.original, {this.code, this.status});

  final Object original;
  final String? code;
  final int? status;
}

/// Falha de rede já embrulhada por um pacote; [message] traz a causa.
final class NetworkFailure {
  const NetworkFailure(this.original, this.message);

  final Object original;
  final String message;
}

AppError mapError(Object cause, {required Operation op}) {
  if (cause is AppError) return cause;
  if (cause is RemoteFailure) {
    return AppError(_remote(cause, op), cause.original);
  }
  if (cause is NetworkFailure) {
    return AppError(_network(cause.message, op), cause.original);
  }
  if (cause is TimeoutException ||
      cause is SocketException ||
      cause is http.ClientException) {
    return AppError(_network(cause, op), cause);
  }
  return AppError(AppErrorCode.unknown, cause);
}

// Falha antes de conectar: nada foi enviado. ECONNREFUSED no Darwin e no
// Linux (Android).
const _refused = {61, 111};

bool _neverSent(Object cause) {
  if (cause is SocketException && _refused.contains(cause.osError?.errorCode)) {
    return true;
  }
  final text = cause.toString();
  return text.contains('Failed host lookup') ||
      text.contains('Connection refused');
}

/// Na dúvida sobre ter sido enviada, a gravação tem resultado desconhecido.
AppErrorCode _network(Object cause, Operation op) =>
    op == Operation.read || _neverSent(cause)
    ? AppErrorCode.unavailable
    : AppErrorCode.unknownResult;

AppErrorCode _remote(RemoteFailure failure, Operation op) {
  final writing = op != Operation.read;
  final byCode = switch (failure.code) {
    'PGRST000' || 'PGRST001' || 'PGRST002' => AppErrorCode.unavailable,
    'PGRST003' =>
      writing ? AppErrorCode.unknownResult : AppErrorCode.unavailable,
    'PGRST202' || 'PGRST205' || '42P01' => AppErrorCode.outdatedDatabase,
    'CF001' => AppErrorCode.conflict,
    'CF002' || 'NoSuchKey' => AppErrorCode.notFound,
    '23505' || 'KeyAlreadyExists' => AppErrorCode.duplicate,
    '23503' =>
      op == Operation.delete
          ? AppErrorCode.inUse
          : AppErrorCode.missingReference,
    '42501' || 'AccessDenied' => AppErrorCode.forbidden,
    'PGRST301' ||
    'PGRST303' ||
    'session_expired' ||
    'session_not_found' ||
    'refresh_token_not_found' ||
    'refresh_token_already_used' => AppErrorCode.sessionExpired,
    'invalid_credentials' ||
    'user_banned' ||
    'email_not_confirmed' => AppErrorCode.invalidCredentials,
    'current_password_invalid' ||
    'current_password_required' => AppErrorCode.wrongCurrentPassword,
    'weak_password' => AppErrorCode.weakPassword,
    'same_password' => AppErrorCode.samePassword,
    'over_request_rate_limit' => AppErrorCode.rateLimited,
    'EntityTooLarge' => AppErrorCode.fileTooLarge,
    'InvalidMimeType' => AppErrorCode.invalidFileType,
    _ => null,
  };
  if (byCode != null) return byCode;

  return switch (failure.status ?? 0) {
    429 => AppErrorCode.rateLimited,
    502 || 504 when writing => AppErrorCode.unknownResult,
    >= 500 => AppErrorCode.unavailable,
    // O banco respondeu sucesso, mas a resposta chegou ilegível.
    >= 200 && < 300 when writing => AppErrorCode.unknownResult,
    _ => AppErrorCode.unknown,
  };
}
