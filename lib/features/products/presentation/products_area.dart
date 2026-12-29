import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/records.dart';
import '../domain/category_repository.dart';
import '../domain/product_repository.dart';
import 'detail/product_detail_page.dart';
import 'list/product_list_page.dart';

typedef ProductsDeps = ({
  ProductRepository products,
  CategoryRepository categories,
  RecordChanges changes,
});

abstract final class ProductRoutes {
  static const list = '/products';
  static String product(String id) => '/products/$id';
}

/// A segunda aba.
AppArea productsArea(ProductsDeps deps) => AppArea(
  path: ProductRoutes.list,
  label: 'Produtos',
  icon: AppIcons.products,
  place: AreaPlace.tab,
  builder: (context) => ProductListPage(deps: deps),
  routes: (root) => [
    recordRoute(
      missingTitle: 'Este produto não existe mais',
      backLabel: 'Ver os produtos',
      listPath: ProductRoutes.list,
      builder: (context, id) => ProductDetailPage(deps: deps, id: id),
    ),
  ],
);
