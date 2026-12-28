import 'package:http/http.dart' as http;

/// Limita o tempo de cada requisição, do envio ao fim do corpo. Não repete
/// nada.
final class TimeoutClient extends http.BaseClient {
  TimeoutClient(this._inner, {this.timeout = const Duration(seconds: 15)});

  final http.Client _inner;
  final Duration timeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _send(request).timeout(timeout);

  Future<http.StreamedResponse> _send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    final body = await response.stream.toBytes();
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
