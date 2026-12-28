import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_error.dart';
import '../../core/page_result.dart';
import 'supabase_errors.dart';

typedef Rows<T> = Future<PostgrestResponse<List<T>>> Function(int from, int to);

const _outOfRange = 'PGRST103';
const _block = 1000;

Never _fail(Object cause, StackTrace stack) => Error.throwWithStackTrace(
  mapSupabaseError(cause, op: Operation.read),
  stack,
);

/// Uma página de [size] itens, 20 por padrão. Além do fim, o PostgREST responde PGRST103 ou lista
/// vazia: o total diz para onde a tela deve voltar. [rows] pede contagem exata.
Future<PageResult<T>> fetchPage<T>(
  int page,
  Rows<T> rows,
  Future<int> Function() total, {
  int size = pageSize,
}) async {
  final from = (page - 1) * size;
  try {
    try {
      final response = await rows(from, from + size - 1);
      if (response.data.isNotEmpty || page == 1) {
        return PageResult(response.data, response.count);
      }
    } on PostgrestException catch (error) {
      if (error.code != _outOfRange) rethrow;
    }
    return PageResult(const [], await total());
  } on Object catch (cause, stack) {
    _fail(cause, stack);
  }
}

/// Todas as linhas de uma consulta com ordem total e contagem exata. Avança
/// pelo que recebeu, porque o projeto pode limitar abaixo do bloco. Se os
/// dados mudarem no meio, falha: uma leitura incompleta não pode parecer
/// completa.
Future<List<T>> fetchAll<T>(
  Rows<T> rows,
  String Function(T row) key, {
  bool Function()? isCancelled,
}) async {
  final items = <T>[];
  final keys = <String>{};
  int? total;

  void stopIfCancelled() {
    if (isCancelled?.call() ?? false) throw const ReadCancelled();
  }

  do {
    stopIfCancelled();
    final PostgrestResponse<List<T>> response;
    try {
      response = await rows(items.length, items.length + _block - 1);
    } on Object catch (cause, stack) {
      // Além do fim no meio da leitura: linhas sumiram.
      if (cause is PostgrestException && cause.code == _outOfRange) {
        throw AppError(AppErrorCode.dataChanged, cause);
      }
      _fail(cause, stack);
    }
    stopIfCancelled();

    total ??= response.count;
    if (response.count != total ||
        (response.data.isEmpty && items.length < total)) {
      throw const AppError(AppErrorCode.dataChanged);
    }
    for (final row in response.data) {
      keys.add(key(row));
      items.add(row);
    }
    if (keys.length != items.length) {
      throw const AppError(AppErrorCode.dataChanged);
    }
  } while (items.length < total);

  return items;
}

/// Escapa o que o `ilike` trata como curinga. O `*` digitado vira `_`.
String escapeSearch(String term) => term
    .replaceAllMapped(RegExp(r'[\\%_]'), (match) => '\\${match[0]}')
    .replaceAll('*', '_');
