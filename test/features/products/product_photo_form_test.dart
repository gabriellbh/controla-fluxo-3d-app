import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:flutter_test/flutter_test.dart';

import '../channels/channels_fakes.dart' show channelInput;
import '../materials/materials_app.dart' show tapOn, smallScreen;
import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';
import 'products_app.dart';

void main() {
  late ProductWorld world;
  late String shopee;

  setUp(() {
    world = newWorld();
    shopee = world.channels.add(
      channelInput('Shopee', basis: FixedFeeBasis.perUnit),
      isDefault: true,
    );
  });

  ProductSeed seed({String? photoId}) => ProductSeed(
    name: 'Vaso',
    isActive: true,
    photoId: photoId,
    costOrigin: CostOrigin.manual,
    unitCost: d('10'),
    salePrice: d('30.00'),
    fees: fees(channelId: shopee),
  );

  Future<void> choose(WidgetTester tester, String action) async {
    await tapOn(tester, find.text(action));
    await tapOn(tester, find.text('Escolher da galeria'));
  }

  testWidgets('RF-M010-08: escolhe, vê a prévia e salva a foto', (
    tester,
  ) async {
    final id = world.products.add(seed(photoId: 'old'));
    await openProducts(tester, world, location: '/products/$id/edit');
    await choose(tester, 'Trocar foto');
    expect(find.bySemanticsLabel('Prévia da foto escolhida'), findsOneWidget);
    await tapOn(tester, find.text('Salvar alterações'));

    expect(world.photos.uploaded.keys, ['new-1']);
    expect(world.products.updated.single.details.photoId, 'new-1');
    expect(world.photos.removed, ['old']);
  });

  testWidgets('RF-M010-08: remover apaga a foto depois de gravar', (
    tester,
  ) async {
    final id = world.products.add(seed(photoId: 'old'));
    await openProducts(tester, world, location: '/products/$id/edit');
    await tapOn(tester, find.text('Remover'));
    expect(find.text('Adicionar foto'), findsOneWidget);
    await tapOn(tester, find.text('Salvar alterações'));

    expect(world.products.updated.single.details.photoId, isNull);
    expect(world.photos.removed, ['old']);
  });

  testWidgets('RN-M010-05: falha no envio mantém o formulário e a foto', (
    tester,
  ) async {
    final id = world.products.add(seed(photoId: 'old'));
    world.photos.failUpload = const AppError(AppErrorCode.unavailable);
    await openProducts(tester, world, location: '/products/$id/edit');
    await choose(tester, 'Trocar foto');
    await tapOn(tester, find.text('Salvar alterações'));

    expect(
      find.textContaining('Não foi possível enviar a foto'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Prévia da foto escolhida'), findsOneWidget);
    expect(world.products.updated, isEmpty);
    expect(world.photos.removed, isNot(contains('old')));
  });

  testWidgets('CA-M010-12: a cópia envia arquivo próprio', (tester) async {
    final id = world.products.add(seed(photoId: 'original'));
    await openProducts(tester, world, location: '/products/new?from=$id');
    await tapOn(tester, find.text('Salvar produto'));

    expect(world.products.created.single.details.photoId, 'new-1');
    expect(world.photos.removed, isEmpty);
  });

  testWidgets('CA-M010-06: sem a câmera, a galeria continua', (tester) async {
    world.photoSource.cameraDenied = true;
    await openProducts(tester, world, location: '/products/new');
    await tapOn(tester, find.text('Adicionar foto'));
    await tapOn(tester, find.text('Tirar foto'));
    expect(find.text('O aplicativo não tem acesso à câmera.'), findsOneWidget);
    await tapOn(tester, find.text('Escolher da galeria'));

    expect(world.photoSource.picked, [PhotoOrigin.camera, PhotoOrigin.gallery]);
    expect(find.text('Trocar foto'), findsOneWidget);
  });

  testWidgets('RN-M010-03: imagem ilegível é explicada', (tester) async {
    world.codec.unreadable = true;
    await openProducts(tester, world, location: '/products/new');
    await choose(tester, 'Adicionar foto');

    expect(find.textContaining('Não foi possível ler'), findsOneWidget);
    expect(find.text('Adicionar foto'), findsOneWidget);
  });

  testWidgets('RF-M010-08: salvar espera a foto ficar pronta', (tester) async {
    final id = world.products.add(seed());
    final gate = world.codec.gate = Completer<void>();
    await openProducts(tester, world, location: '/products/$id/edit');
    await tapOn(tester, find.text('Adicionar foto'));
    await tester.tap(find.text('Escolher da galeria'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(find.bySemanticsLabel('Preparando a foto'), findsOneWidget);
    await tester.tap(find.text('Salvar alterações'));
    await tester.pump();
    expect(world.products.updated, isEmpty);

    gate.complete();
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Salvar alterações'));
    expect(world.products.updated, hasLength(1));
  });

  testWidgets('RF-M010-08: recorta em quadrado, só com botões', (tester) async {
    await openProducts(tester, world, location: '/products/new');
    await choose(tester, 'Adicionar foto');
    await tapOn(tester, find.text('Recortar'));
    await tapOn(tester, find.byTooltip('Aproximar'));
    await tapOn(tester, find.byTooltip('Ver mais à esquerda'));
    await tapOn(tester, find.text('Usar recorte'));

    final crop = world.codec.crops.last!;
    // A foto é 4:3: o quadrado cobre três quartos da largura, menos o zoom.
    expect(crop.width, 6000);
    expect(crop.height, 8000);
    expect(crop.left, lessThan(2000));
  });

  testWidgets('CA-M010-16: cabe em 360 px com fonte em 200%', (tester) async {
    smallScreen(tester);
    await openProducts(tester, world, location: '/products/new');
    await choose(tester, 'Adicionar foto');
    await tapOn(tester, find.text('Recortar'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('RF-M010-02: foto que não carrega oferece tentar de novo', (
    tester,
  ) async {
    smallScreen(tester);
    final id = world.products.add(seed(photoId: 'old'));
    world.photos.failing.add('old');
    await openProducts(tester, world, location: '/products/$id');
    expect(find.text('Não foi possível carregar a foto.'), findsOneWidget);

    world.photos.failing.clear();
    await tapOn(tester, find.text('Tentar novamente'));
    expect(find.text('Não foi possível carregar a foto.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
