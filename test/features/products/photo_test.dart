import 'dart:async';
import 'dart:typed_data';

import 'package:controla_fluxo_3d/app/photo_cleanup.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo_cache.dart';
import 'package:controla_fluxo_3d/shared/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../materials/materials_app.dart' show tapOn;
import 'product_fixtures.dart';
import 'products_app.dart';
import 'products_fakes.dart';

void main() {
  group('PhotoCache', () {
    late FakePhotos photos;

    setUp(() => photos = FakePhotos()..bytes = Uint8List(10));

    test('RN-M010-04: um pedido por foto e tamanho', () async {
      final cache = PhotoCache(photos);
      await Future.wait([
        cache.get('a', PhotoSize.thumb),
        cache.get('a', PhotoSize.thumb),
      ]);
      await cache.get('a', PhotoSize.thumb);
      await cache.get('a', PhotoSize.full);
      expect(photos.requests, ['a/thumb.jpg', 'a/full.jpg']);
    });

    test('RN-M010-04: passado o limite, sai a usada há mais tempo', () async {
      final cache = PhotoCache(photos, maxBytes: 25);
      await cache.get('a', PhotoSize.thumb);
      await cache.get('b', PhotoSize.thumb);
      await cache.get('a', PhotoSize.thumb);
      await cache.get('c', PhotoSize.thumb);
      expect(cache.peek('a', PhotoSize.thumb), isNotNull);
      expect(cache.peek('b', PhotoSize.thumb), isNull);
      expect(cache.size, 20);
    });

    test('RN-M010-04: a falha não é guardada', () async {
      final cache = PhotoCache(photos);
      photos.failing.add('a');
      await expectLater(
        cache.get('a', PhotoSize.thumb),
        throwsA(isA<AppError>()),
      );
      photos.failing.clear();
      await cache.get('a', PhotoSize.thumb);
      expect(photos.requests, hasLength(2));
    });

    test('CA-M010-15: limpar descarta também o que ainda chega', () async {
      final cache = PhotoCache(photos);
      await cache.get('a', PhotoSize.thumb);
      photos.gate = Completer();
      final late_ = cache.get('b', PhotoSize.thumb);
      cache.clear();
      photos.gate!.complete();
      await late_;
      expect(cache.size, 0);
      expect(cache.peek('a', PhotoSize.thumb), isNull);
      expect(cache.peek('b', PhotoSize.thumb), isNull);
    });
  });

  group('nas telas', () {
    late ProductWorld world;

    setUp(() => world = newWorld());

    testWidgets('RN-M010-04: a lista baixa só miniaturas; a falha de uma '
        'mostra o ícone sem afetar a linha', (tester) async {
      world.photos.failing.add('ruim');
      world.products
        ..add(product(photoId: 'boa', name: 'Com foto'))
        ..add(product(photoId: 'ruim', name: 'Com falha'))
        ..add(product(name: 'Sem foto'));
      await openProducts(tester, world);

      expect(
        world.photos.requests,
        unorderedEquals(['boa/thumb.jpg', 'ruim/thumb.jpg']),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(CfListRow), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('RF-M010-02: o detalhe mostra a foto inteira', (tester) async {
      final id = world.products.add(product(photoId: 'boa'));
      await openProducts(tester, world, location: '/products/$id');
      expect(world.photos.requests, contains('boa/full.jpg'));
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('RF-M010-05: excluir o produto apaga os arquivos da foto, e '
        'a falha nisso não desfaz a exclusão', (tester) async {
      world.photos.failing.add('boa');
      final id = world.products.add(product(photoId: 'boa'));
      await openProducts(tester, world, location: '/products/$id');
      await tapOn(tester, find.byTooltip('Ações do produto'));
      await tapOn(tester, find.text('Excluir'));
      await tapOn(tester, find.text('Excluir produto'));
      expect(world.photos.removed, ['boa']);
      expect(find.text('Produto excluído.'), findsOneWidget);
    });

    testWidgets('CA-M010-15: sair da conta apaga as fotos', (tester) async {
      world.products.add(product(photoId: 'boa'));
      await openProducts(tester, world);
      final subscription = clearPhotosOnAccountChange(
        world.h.cubit,
        world.photoCache,
      );
      addTearDown(subscription.cancel);
      expect(world.photoCache.size, greaterThan(0));

      await tester.runAsync<void>(world.h.cubit.signOut);
      await tester.pumpAndSettle();
      expect(world.photoCache.size, 0);
    });
  });
}
