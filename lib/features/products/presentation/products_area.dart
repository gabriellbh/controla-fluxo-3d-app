import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../../../shared/forms/missing_record.dart';
import '../../channels/domain/channel_repository.dart';
import '../../materials/domain/material_type_repository.dart';
import '../../materials/domain/roll_repository.dart';
import '../../printers/domain/printer_repository.dart';
import '../../settings/domain/settings_repository.dart';
import '../../simulations/domain/simulation_repository.dart';
import '../domain/category_repository.dart';
import '../domain/photo.dart';
import '../domain/photo_cache.dart';
import '../domain/product_repository.dart';
import '../domain/save_product.dart';
import 'categories/category_list_page.dart';
import 'cost/recalculate_page.dart';
import 'cost/set_cost_page.dart';
import 'detail/product_detail_page.dart';
import 'form/product_form_page.dart';
import 'list/product_list_page.dart';

typedef ProductsDeps = ({
  ProductRepository products,
  CategoryRepository categories,
  PhotoCache photos,
  SaveProduct saveProduct,
  PhotoSource photoSource,
  PhotoCodec photoCodec,
  PrinterRepository printers,
  MaterialTypeRepository types,
  RollRepository rolls,
  ChannelRepository channels,
  SettingsRepository settings,
  SimulationRepository simulations,
  RecordChanges changes,
  OpenForms forms,
});

abstract final class ProductRoutes {
  static const list = '/products';
  static const create = '/products/new';
  static const categories = '/products/categories';
  static String edit(String id) => '/products/$id/edit';
  static String copy(String id) => '/products/new?from=$id';
  static String recalculate(String id) => '/products/$id/recalculate';
  static String cost(String id) => '/products/$id/cost';
  static String fromSimulation(String id) => '/products/new?simulation=$id';
  static String product(String id) => '/products/$id';
}

Widget _missing(BuildContext context) => MissingRecordScreen(
  title: 'Este produto não existe mais',
  backLabel: 'Ver os produtos',
  onBack: () => context.go(ProductRoutes.list),
);

/// A segunda aba.
AppArea productsArea(ProductsDeps deps) => AppArea(
  path: ProductRoutes.list,
  label: 'Produtos',
  icon: AppIcons.products,
  place: AreaPlace.tab,
  builder: (context) => ProductListPage(deps: deps),
  routes: (root) => [
    formRoute(
      root,
      path: 'new',
      builder: (context, state) {
        final from = state.uri.queryParameters['from'];
        final simulation = state.uri.queryParameters['simulation'];
        // `simulation` vence `from`.
        final id = simulation ?? from;
        if (id != null && !isRecordId(id)) return _missing(context);
        return ProductFormPage(
          deps: deps,
          copyOf: simulation == null ? from : null,
          simulationId: simulation,
        );
      },
    ),
    pageRoute(
      path: 'categories',
      builder: (context, state) => CategoryListPage(deps: deps),
    ),
    formRoute(
      root,
      path: ':id/edit',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return isRecordId(id)
            ? ProductFormPage(deps: deps, editId: id)
            : _missing(context);
      },
    ),
    for (final (path, page) in [
      ('recalculate', RecalculatePage.new),
      ('cost', SetCostPage.new),
    ])
      formRoute(
        root,
        path: ':id/$path',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return isRecordId(id) ? page(deps: deps, id: id) : _missing(context);
        },
      ),
    recordRoute(
      missingTitle: 'Este produto não existe mais',
      backLabel: 'Ver os produtos',
      listPath: ProductRoutes.list,
      builder: (context, id) => ProductDetailPage(deps: deps, id: id),
    ),
  ],
);
