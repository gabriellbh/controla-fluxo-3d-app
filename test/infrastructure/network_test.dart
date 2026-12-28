import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/infrastructure/http/retry_read.dart';
import 'package:controla_fluxo_3d/infrastructure/http/timeout_client.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('RN-M001-03: o tempo limite padrão é de 15 segundos', () {
    final client = TimeoutClient(
      MockClient((_) async => http.Response('', 200)),
    );
    expect(client.timeout, const Duration(seconds: 15));
  });

  test('RN-M001-04: gravação sem resposta chega uma só vez e tem resultado '
      'desconhecido', () async {
    var requests = 0;
    final rest = PostgrestClient(
      'http://localhost/rest/v1',
      retryEnabled: false,
      httpClient: TimeoutClient(
        MockClient((_) {
          requests++;
          return Completer<http.Response>().future;
        }),
        timeout: const Duration(milliseconds: 20),
      ),
    );

    try {
      await rest.rpc<Object?>('create_sale');
      fail('deveria falhar');
    } on Object catch (cause) {
      expect(
        mapSupabaseError(cause, op: Operation.write).code,
        AppErrorCode.unknownResult,
      );
    }
    expect(requests, 1);
  });

  test('RN-M001-03: o limite vale também para o corpo da resposta', () async {
    final client = TimeoutClient(
      MockClient.streaming(
        (_, _) async =>
            http.StreamedResponse(StreamController<List<int>>().stream, 200),
      ),
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(
      client.get(Uri.parse('http://localhost')),
      throwsA(isA<TimeoutException>()),
    );
  });

  group('retryRead', () {
    Future<(Object?, int, List<Duration>)> run(List<Object?> outcomes) async {
      var calls = 0;
      final waits = <Duration>[];
      Object? result;
      try {
        result = await retryRead<Object?>(() async {
          final outcome = outcomes[calls++];
          if (outcome is Exception) throw outcome;
          return outcome;
        }, wait: (delay) async => waits.add(delay));
      } on AppError catch (error) {
        result = error.code;
      }
      return (result, calls, waits);
    }

    final down = TimeoutException('x');
    const half = Duration(milliseconds: 500);
    const oneAndHalf = Duration(milliseconds: 1500);

    test('RN-M001-03: repete até a leitura responder', () async {
      final (result, calls, waits) = await run([down, down, 'ok']);
      expect((result, calls), ('ok', 3));
      expect(waits, [half, oneAndHalf]);
    });

    test('RN-M001-03: desiste depois de 2 repetições', () async {
      final (result, calls, waits) = await run([down, down, down, 'ok']);
      expect((result, calls), (AppErrorCode.unavailable, 3));
      expect(waits, hasLength(2));
    });

    test('RN-M001-03: não repete outro tipo de falha', () async {
      final (result, calls, _) = await run([
        const PostgrestException(message: 'x', code: '42501'),
        'ok',
      ]);
      expect((result, calls), (AppErrorCode.forbidden, 1));
    });
  });
}
