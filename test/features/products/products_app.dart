import 'package:controla_fluxo_3d/app/origin_slots.dart';
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo_cache.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/features/products/domain/save_product.dart';
import 'package:controla_fluxo_3d/features/products/presentation/products_area.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/load_sources.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/simulations_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart' show channelInput;
import '../printers/printers_fakes.dart' show printerInput;
import '../simulations/simulation_fixtures.dart';
import '../simulations/simulations_app.dart';
import 'product_fixtures.dart';
import 'products_fakes.dart';

/// Os cadastros das simulações e o catálogo, sobre o mesmo aviso.
class ProductWorld extends SimulationWorld {
  ProductWorld(super.h);

  late final products = FakeProducts(materials.changes);
  late final categories = FakeCategories(materials.changes);

  late String _printer, _type, _channel;

  /// Um produto calculado com os cadastros deste mundo, como estão agora.
  /// Sem [composed], só com os dados técnicos.
  Future<ProductSeed> registered({bool composed = true}) async {
    this.settings.fill();
    _printer = printers.add(printerInput('A1 Mini'), isDefault: true);
    printers.add(printerInput('Outra', price: '4800.00'));
    _type = materials.addType('PLA', '110');
    _channel = channels.add(
      channelInput('Shopee', basis: FixedFeeBasis.perUnit),
      isDefault: true,
    );
    final sources = await LoadSources(
      printers: printers,
      types: materials.typeRepository,
      rolls: materials.rollRepository,
      channels: channels,
      settings: this.settings,
    )();
    final snapshot = costing(
      from: draft(
        printerId: _printer,
        channelId: _channel,
        materials: [row(materialTypeId: _type)],
      ),
      with_: sources,
    );
    return ProductSeed(
      name: 'Suporte',
      isActive: true,
      costOrigin: composed ? CostOrigin.simulation : CostOrigin.manual,
      unitCost: composed ? snapshot.cost.unitCost : d('5.000000'),
      salePrice: d('30.00'),
      suggestedPrice: composed ? snapshot.quote.suggested.price : null,
      fees: feesFromCosting(snapshot),
      technical: technicalOf(snapshot, null),
      costing: composed ? snapshot : null,
    );
  }

  void setMaterialCost(String? cost) {
    final current = materials.types[_type]!;
    materials.types[_type] = (
      name: current.name,
      cost: cost == null ? null : Decimal(cost),
      version: current.version + 1,
      costAt: current.costAt,
    );
  }

  Future<void> archivePrinter() => printers.archive((id: _printer, version: 1));

  final photos = FakePhotos();
  late final photoCache = PhotoCache(photos);
  final photoSource = FakePhotoSource();
  final codec = FakeCodec();
  var _photoIds = 0;
  late final saveProduct = SaveProduct(
    photos,
    photoCache,
    newId: () => 'new-${++_photoIds}',
  );

  ProductsDeps get productDeps => (
    products: products,
    categories: categories,
    photos: photoCache,
    saveProduct: saveProduct,
    photoSource: photoSource,
    photoCodec: codec,
    printers: printers,
    types: materials.typeRepository,
    rolls: materials.rollRepository,
    channels: channels,
    settings: this.settings,
    simulations: simulations,
    changes: materials.changes,
    forms: h.forms,
  );
}

/// O aplicativo com as áreas, aberto em [location].
Future<GoRouter> openProducts(
  WidgetTester tester,
  ProductWorld world, {
  String location = '/products',
}) async {
  world.products
    ..sourceOf = world.simulations.find
    ..approve = (source) => world.simulations.setStatus(
      source.info.target,
      SimulationStatus.approved,
    );
  final deps = world.productDeps;
  final router = await pumpApp(
    tester,
    world.h,
    areas: [
      simulationsArea(world.deps, slots: originSlots(deps)),
      productsArea(deps),
      // As demais, para os atalhos terem destino.
      ...allAreas(world).skip(1),
    ],
  );
  await tester.pumpAndSettle();
  router.go(location);
  await tester.pumpAndSettle();
  return router;
}

/// Para os testes que não precisam de sessão nova.
ProductWorld newWorld() => ProductWorld(SessionHarness());
