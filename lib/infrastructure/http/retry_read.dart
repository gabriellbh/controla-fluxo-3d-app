import '../../core/errors/app_error.dart';
import '../supabase/supabase_errors.dart';

const _delays = [Duration(milliseconds: 500), Duration(milliseconds: 1500)];

/// Só para leitura: repete em banco fora do ar e sempre falha com [AppError].
/// Gravação nunca passa por aqui.
Future<T> retryRead<T>(
  Future<T> Function() read, {
  Future<void> Function(Duration)? wait,
}) async {
  for (var attempt = 0; ; attempt++) {
    try {
      return await read();
    } on Object catch (cause, stack) {
      final error = mapSupabaseError(cause, op: Operation.read);
      if (error.code != AppErrorCode.unavailable || attempt == _delays.length) {
        Error.throwWithStackTrace(error, stack);
      }
      await (wait ?? Future<void>.delayed)(_delays[attempt]);
    }
  }
}
