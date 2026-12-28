import 'package:http/http.dart' as http;

import '../../../core/errors/app_error.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/log.dart';
import '../../../infrastructure/http/retry_read.dart';
import '../domain/connection_repository.dart';

/// Consulta a saúde da autenticação, que responde sem sessão. Não usa tabela,
/// porque visitante não lê nada.
final class HealthConnectionRepository implements ConnectionRepository {
  HealthConnectionRepository(
    this._http, {
    required String supabaseUrl,
    required String publishableKey,
    required this._log,
    this._wait,
  }) : _uri = Uri.parse('$supabaseUrl/auth/v1/health'),
       _key = publishableKey;

  final http.Client _http;
  final Uri _uri;
  final String _key;
  final AppLog _log;
  final Future<void> Function(Duration)? _wait;

  @override
  Future<void> check() async {
    try {
      await retryRead(() async {
        final response = await _http.get(_uri, headers: {'apikey': _key});
        if (response.statusCode != 200) {
          throw mapError(
            RemoteFailure(
              'HTTP ${response.statusCode}',
              status: response.statusCode,
            ),
            op: Operation.read,
          );
        }
      }, wait: _wait);
    } on AppError catch (error) {
      _log.failure('connection check', error);
      rethrow;
    }
  }
}
