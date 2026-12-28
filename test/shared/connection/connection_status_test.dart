import 'dart:async';

import 'package:controla_fluxo_3d/core/network_signals.dart';
import 'package:controla_fluxo_3d/infrastructure/http/reachability_client.dart';
import 'package:controla_fluxo_3d/shared/connection/connection_status_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test(
    'RF-M003-19: sem interface de rede ou sem resposta é sem conexão',
    () async {
      final interface = StreamController<bool>();
      final signals = NetworkSignals();
      final cubit = ConnectionStatusCubit(
        interface: interface.stream,
        reached: signals.reached,
      );
      expect(cubit.state, isFalse);

      interface.add(false);
      await settle();
      expect(cubit.state, isTrue);
      interface.add(true);
      await settle();
      expect(cubit.state, isFalse);

      signals.report(reached: false);
      await settle();
      expect(cubit.state, isTrue);
      signals.report(reached: true);
      await settle();
      expect(cubit.state, isFalse);

      // A rede voltar já desliga a faixa, sem esperar o próximo pedido.
      signals.report(reached: false);
      interface
        ..add(false)
        ..add(true);
      await settle();
      expect(cubit.state, isFalse);
      await cubit.close();
      await interface.close();
    },
  );

  for (final (name, handler, reached) in [
    ('resposta', (http.Request _) async => http.Response('', 200), true),
    ('recusa', (http.Request _) async => http.Response('', 401), true),
    (
      'erro do servidor',
      (http.Request _) async => http.Response('', 503),
      false,
    ),
    (
      'falha de rede',
      (http.Request _) async => throw http.ClientException('x'),
      false,
    ),
  ]) {
    test('RF-M003-19: $name informa o estado da conexão', () async {
      final signals = NetworkSignals();
      final seen = <bool>[];
      signals.reached.listen(seen.add);
      final client = ReachabilityClient(MockClient(handler), signals);

      try {
        await client.get(Uri.parse('http://x.test'));
      } on http.ClientException {
        // A falha continua sendo de quem pediu.
      }
      await settle();

      expect(seen, [reached]);
    });
  }
}
