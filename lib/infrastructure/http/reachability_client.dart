import 'package:http/http.dart' as http;

import '../../core/network_signals.dart';

/// Toda resposta do servidor desliga a faixa de sem conexão; falha de rede ou
/// servidor fora do ar a liga (RF-M003-19). Não altera o pedido nem o erro.
final class ReachabilityClient extends http.BaseClient {
  ReachabilityClient(this._inner, this._signals);

  final http.Client _inner;
  final NetworkSignals _signals;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    try {
      final response = await _inner.send(request);
      _signals.report(reached: response.statusCode < 500);
      return response;
    } on http.RequestAbortedException {
      // Cancelado por quem pediu: não diz nada sobre a rede.
      rethrow;
    } on Object {
      _signals.report(reached: false);
      rethrow;
    }
  }

  @override
  void close() => _inner.close();
}
