import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/log.dart';
import 'package:controla_fluxo_3d/features/connection/data/health_connection_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  HealthConnectionRepository repository(
    Future<http.Response> Function(http.Request) handler,
    List<String> logs,
  ) => HealthConnectionRepository(
    MockClient(handler),
    supabaseUrl: 'http://localhost:54321',
    publishableKey: 'sb_publishable_x',
    log: AppLog(verbose: false, sink: logs.add),
    wait: (_) async {},
  );

  test('RF-M001-09: consulta a saúde com a chave pública', () async {
    late http.Request sent;
    await repository((request) async {
      sent = request;
      return http.Response('{}', 200);
    }, []).check();
    expect(sent.url.toString(), 'http://localhost:54321/auth/v1/health');
    expect(sent.headers['apikey'], 'sb_publishable_x');
  });

  test('RF-M001-09: fora do ar repete e falha como unavailable', () async {
    var requests = 0;
    final logs = <String>[];
    await expectLater(
      repository((_) async {
        requests++;
        return http.Response('erro interno', 503);
      }, logs).check(),
      throwsA(
        isA<AppError>().having((e) => e.code, 'code', AppErrorCode.unavailable),
      ),
    );
    expect(requests, 3);
    expect(logs, ['connection check failed: unavailable']);
  });
}
