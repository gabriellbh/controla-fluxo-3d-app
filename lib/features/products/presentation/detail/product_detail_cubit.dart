import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../domain/product.dart';
import '../../domain/product_repository.dart';

/// Um produto aberto e as ações sobre ele.
class ProductDetailCubit extends RecordDetailCubit<Product> with SingleAction {
  ProductDetailCubit({
    required super.id,
    required this._products,
    required super.changes,
  }) : super(read: () => _products.find(id), entity: 'product');

  final ProductRepository _products;

  Future<ActionResult?> setActive(Product product, {required bool isActive}) =>
      act(() => _products.setActive(product.info.target, isActive: isActive));

  Future<ActionResult?> remove(Product product) =>
      act(() => _products.remove(product.info.id));
}
