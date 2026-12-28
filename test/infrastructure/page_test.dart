import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef _Response = PostgrestResponse<List<int>>;

List<int> _rows(int length) => List.generate(length, (id) => id);

/// Um servidor que devolve no máximo [limit] linhas por vez.
final class _Server {
  _Server(this.data, {this.limit = 1000});

  final List<int> data;
  final int limit;
  final calls = <(int, int)>[];

  Future<_Response> read(int from, int to) async {
    calls.add((from, to));
    final end = [
      to + 1,
      from + limit,
      data.length,
    ].reduce((a, b) => a < b ? a : b);
    return PostgrestResponse(
      data: from >= end ? [] : data.sublist(from, end),
      count: data.length,
    );
  }
}

Matcher _fails(AppErrorCode code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

const _outOfRange = PostgrestException(message: 'x', code: 'PGRST103');

void main() {
  group('fetchPage', () {
    test('RF-M001-11: pede 20 itens e devolve o total', () async {
      final server = _Server(_rows(45));
      final page = await fetchPage(2, server.read, () async => 45);
      expect(server.calls, [(20, 39)]);
      expect(page.items, _rows(45).sublist(20, 40));
      expect(page.total, 45);
    });

    for (final (name, rows) in [
      ('PGRST103', (int _, int _) async => throw _outOfRange),
      (
        'lista vazia',
        (int _, int _) async =>
            const PostgrestResponse<List<int>>(data: [], count: 0),
      ),
    ]) {
      test('RF-M001-11: além do fim ($name) devolve o total', () async {
        final page = await fetchPage<int>(3, rows, () async => 25);
        expect(page.items, isEmpty);
        expect(page.total, 25);
      });
    }

    test('RF-M001-11: primeira página vazia não consulta o total', () async {
      final page = await fetchPage(
        1,
        _Server([]).read,
        () async => fail('não deveria contar'),
      );
      expect(page.total, 0);
    });

    test('RF-M001-08: a falha do banco sai como AppError', () async {
      await expectLater(
        fetchPage<int>(
          1,
          (_, _) async =>
              throw const PostgrestException(message: 'x', code: '42501'),
          () async => 0,
        ),
        _fails(AppErrorCode.forbidden),
      );
    });
  });

  group('fetchAll (D80)', () {
    Future<List<int>> all(
      Future<_Response> Function(int, int) rows, {
      bool Function()? isCancelled,
    }) => fetchAll(rows, (row) => '$row', isCancelled: isCancelled);

    test('RF-M001-11: lê 2.500 linhas em blocos, sem repetição', () async {
      final server = _Server(_rows(2500));
      expect(await all(server.read), _rows(2500));
      expect(server.calls, [(0, 999), (1000, 1999), (2000, 2999)]);
    });

    test('RF-M001-11: avança pelo recebido com limite menor', () async {
      final server = _Server(_rows(900), limit: 400);
      expect(await all(server.read), _rows(900));
      expect(server.calls.map((c) => c.$1), [0, 400, 800]);
    });

    test('RF-M001-11: sem linhas, devolve vazio', () async {
      expect(await all(_Server([]).read), isEmpty);
    });

    for (final (name, second) in <(String, _Response? Function())>[
      (
        'o total muda',
        () => PostgrestResponse(data: _rows(1500).sublist(1000), count: 1501),
      ),
      (
        'um bloco vem vazio antes do fim',
        () => const PostgrestResponse(data: [], count: 1500),
      ),
      (
        'uma chave se repete',
        () => PostgrestResponse(data: _rows(1499).sublist(999), count: 1500),
      ),
      ('o intervalo deixa de existir', () => null),
    ]) {
      test('RF-M001-11: falha quando $name', () async {
        final first = _Server(_rows(1500));
        await expectLater(
          all(
            (from, to) async => from == 0
                ? await first.read(from, to)
                : second() ?? (throw _outOfRange),
          ),
          _fails(AppErrorCode.dataChanged),
        );
      });
    }

    test('RF-M001-11: a falha do banco sai como AppError', () async {
      await expectLater(
        all(
          (_, _) async =>
              throw const PostgrestException(message: 'x', code: '42501'),
        ),
        _fails(AppErrorCode.forbidden),
      );
    });

    test('RF-M001-11: cancelada, para de ler e não devolve nada', () async {
      final server = _Server(_rows(2500));
      var cancelled = false;
      await expectLater(
        all((from, to) {
          cancelled = true;
          return server.read(from, to);
        }, isCancelled: () => cancelled),
        throwsA(isA<ReadCancelled>()),
      );
      expect(server.calls, hasLength(1));
    });
  });

  test('RF-M001-11: escapa os curingas da busca', () {
    expect(escapeSearch(r'50%_a\b*c'), r'50\%\_a\\b_c');
  });
}
