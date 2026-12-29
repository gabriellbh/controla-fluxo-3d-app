import 'package:controla_fluxo_3d/features/products/presentation/products_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../simulations/simulations_app.dart';
import 'products_fakes.dart';

/// Os cadastros das simulações e o catálogo, sobre o mesmo aviso.
class ProductWorld extends SimulationWorld {
  ProductWorld(super.h);

  late final products = FakeProducts(materials.changes);
  late final categories = FakeCategories(materials.changes);

  ProductsDeps get productDeps => (
    products: products,
    categories: categories,
    printers: printers,
    types: materials.typeRepository,
    rolls: materials.rollRepository,
    channels: channels,
    settings: settings,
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
  final router = await pumpApp(
    tester,
    world.h,
    areas: [productsArea(world.productDeps)],
  );
  await tester.pumpAndSettle();
  router.go(location);
  await tester.pumpAndSettle();
  return router;
}

/// Para os testes que não precisam de sessão nova.
ProductWorld newWorld() => ProductWorld(SessionHarness());
