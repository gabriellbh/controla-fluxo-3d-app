import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'vectors.dart';

String read(String group) =>
    File('test/fixtures/pricing/$group.jsonl').readAsStringSync();

void main() {
  for (final group in [
    'arithmetic',
    'precision',
    'batch',
    'price',
    'sale',
    'support',
    'random',
  ]) {
    test('CA-M007-01, RN-M007-04: vetores do web, grupo $group', () {
      final failures = checkVectors(read(group));
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  test('RF-M007-03: arquivo cortado não passa', () {
    final lines = read('precision').trimRight().split('\n')..removeLast();
    expect(checkVectors(lines.join('\n')), [startsWith('arquivo cortado')]);
  });

  test('CA-M007-08: versão das regras diferente não passa', () {
    final other = read('precision')
        .replaceFirst('"rulesVersion":1', '"rulesVersion":2');
    expect(checkVectors(other), [startsWith('versão das regras')]);
  });

  test('RN-M007-04: a diferença mostra função e linha, e para em 10', () {
    final wrong = read('precision').replaceAll('"out":"', '"out":"9');
    final failures = checkVectors(wrong);
    expect(failures, hasLength(10));
    expect(failures.first, startsWith('divide, linha 2'));
  });

  test('CA-M007-04: o motor não alcança Flutter nem rede', () {
    final directive = RegExp(
      r"""^(?:import|export)\s+['"]([^'"]+)['"]""",
      multiLine: true,
    );
    final pending = Directory('lib/features/pricing/domain')
        .listSync()
        .map((file) => Uri.file(file.path))
        .toList();
    final seen = <String>{};
    final external = <String>{};
    while (pending.isNotEmpty) {
      final file = pending.removeLast();
      if (!seen.add(file.path)) continue;
      final source = File(file.path).readAsStringSync();
      for (final match in directive.allMatches(source)) {
        final target = Uri.parse(match[1]!);
        if (target.hasScheme) {
          external.add('$target');
        } else {
          pending.add(file.resolveUri(target));
        }
      }
    }
    // `dart:async` é Dart puro, usado pela paginação de `core/`.
    expect(external, {'dart:async', 'package:decimal/decimal.dart'});
  });
}
