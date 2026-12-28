import 'dart:convert';

import 'package:http/http.dart' as http;

/// Nota quando a renovação da sessão é recusada por usuário banido. O cliente
/// de autenticação apaga a sessão e descarta o motivo, e sem ele a conta
/// desativada pareceria uma sessão expirada (CA-M002-03).
final class RevocationDetector extends http.BaseClient {
  RevocationDetector(this._inner);

  final http.Client _inner;
  bool _revoked = false;

  /// Vale até o próximo login.
  bool get revoked => _revoked;

  void reset() => _revoked = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    if (response.statusCode < 400 ||
        !request.url.path.endsWith('/auth/v1/token') ||
        request.url.queryParameters['grant_type'] != 'refresh_token') {
      return response;
    }
    final body = await response.stream.toBytes();
    if (utf8.decode(body, allowMalformed: true).contains('user_banned')) {
      _revoked = true;
    }
    return http.StreamedResponse(
      http.ByteStream.fromBytes(body),
      response.statusCode,
      contentLength: body.length,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}
