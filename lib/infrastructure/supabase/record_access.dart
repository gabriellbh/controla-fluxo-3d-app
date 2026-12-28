/// O que todo repositório de cadastro faz: traduzir falhas, avisar a sessão
/// expirada e conferir a gravação que não alcançou linha.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_error.dart';
import '../../core/records.dart';
import '../../core/session_signals.dart';
import '../http/retry_read.dart';
import 'supabase_errors.dart';

Future<T> _signal<T>(SessionSignals signals, Future<T> Function() call) async {
  try {
    return await call();
  } on AppError catch (error) {
    if (error.code == AppErrorCode.sessionExpired) signals.expired();
    rethrow;
  }
}

/// Leitura, com repetição em banco fora do ar.
Future<T> guardRead<T>(SessionSignals signals, Future<T> Function() read) =>
    _signal(signals, () => retryRead(read));

/// Gravação: **nunca** repete.
Future<T> guardWrite<T>(
  SessionSignals signals,
  Future<T> Function() write, {
  Operation op = Operation.write,
}) => _signal(signals, () async {
  try {
    return await write();
  } on Object catch (cause, stack) {
    Error.throwWithStackTrace(mapSupabaseError(cause, op: op), stack);
  }
});

/// Zero linhas na alteração: se o registro existe, é conflito; se não, foi
/// excluído.
Future<Never> missedWrite(
  SupabaseClient client,
  String table,
  String id,
) async {
  final rows = await client.from(table).select('id').eq('id', id);
  throw AppError(rows.isEmpty ? AppErrorCode.notFound : AppErrorCode.conflict);
}

/// Linha de detalhe com [recordColumns].
RecordInfo recordInfo(Map<String, dynamic> row) => RecordInfo(
  id: row['id'] as String,
  version: row['version'] as int,
  createdAt: row['created_at'] as String,
  updatedAt: row['updated_at'] as String,
  createdBy: (row['creator'] as Map?)?['name'] as String?,
  updatedBy: (row['editor'] as Map?)?['name'] as String?,
);

const recordColumns =
    'version, created_at, updated_at, '
    'creator:profiles!created_by(name), editor:profiles!updated_by(name)';
