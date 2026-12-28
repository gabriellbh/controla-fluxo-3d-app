import 'dart:io';

import 'package:controla_fluxo_3d/core/draft_store.dart';
import 'package:controla_fluxo_3d/infrastructure/drafts/file_draft_store.dart';
import 'package:flutter_test/flutter_test.dart';

const _sale = DraftKind.sale;

void main() {
  late Directory root;
  FileDraftStore store() => FileDraftStore(directory: () async => root);
  File file(String account) => File('${root.path}/drafts/$account/sale.json');

  setUp(() async => root = await Directory.systemTemp.createTemp('drafts'));
  tearDown(() => root.delete(recursive: true));

  test('CA-M003-05: o rascunho sobrevive a um novo início', () async {
    await store().write('u1', _sale, {'quantity': '2', 'note': 'ção'});

    expect(await store().exists('u1', _sale), isTrue);
    expect(await store().read('u1', _sale), {'quantity': '2', 'note': 'ção'});
    expect(await store().exists('u1', DraftKind.simulation), isFalse);
  });

  test('RN-M003-06: uma conta não lê o rascunho da outra', () async {
    await store().write('u1', _sale, {'a': 1});

    expect(await store().read('u2', _sale), isNull);
  });

  test(
    'RN-M003-06: gravar de novo substitui, sem sobra de temporário',
    () async {
      final drafts = store();
      await drafts.write('u1', _sale, {'a': 1});
      await drafts.write('u1', _sale, {'a': 2});

      expect(await drafts.read('u1', _sale), {'a': 2});
      expect(file('u1').parent.listSync().map((e) => e.uri.pathSegments.last), [
        'sale.json',
      ]);
    },
  );

  test(
    'RN-M003-06: gravações seguidas, sem esperar, ficam com a última',
    () async {
      final drafts = store();
      await Future.wait([
        for (var i = 0; i < 20; i++) drafts.write('u1', _sale, {'a': i}),
      ]);

      expect(await drafts.read('u1', _sale), {'a': 19});
    },
  );

  for (final (name, content) in [
    ('corrompido', '{"version":1,"da'),
    ('de versão desconhecida', '{"version":99,"data":{}}'),
    ('com formato inesperado', '[1,2]'),
  ]) {
    test(
      'RN-M003-06: arquivo $name é tratado como ausente e apagado',
      () async {
        file('u1')
          ..createSync(recursive: true)
          ..writeAsStringSync(content);

        expect(await store().read('u1', _sale), isNull);
        expect(file('u1').existsSync(), isFalse);
      },
    );
  }

  test('RN-M003-06: bytes que não são texto também não derrubam', () async {
    file('u1')
      ..createSync(recursive: true)
      ..writeAsBytesSync([0xff, 0xfe, 0x00]);

    expect(await store().exists('u1', _sale), isFalse);
  });

  test('RN-M003-06: apagar um, e apagar todos na saída', () async {
    final drafts = store();
    await drafts.write('u1', _sale, {});
    await drafts.write('u1', DraftKind.simulation, {});
    await drafts.write('u2', _sale, {});

    await drafts.delete('u1', _sale);
    await drafts.delete('u1', _sale);
    expect(await drafts.exists('u1', DraftKind.simulation), isTrue);

    await drafts.clear();
    expect(await drafts.exists('u1', DraftKind.simulation), isFalse);
    expect(await drafts.exists('u2', _sale), isFalse);
  });
}
