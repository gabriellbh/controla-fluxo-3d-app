import '../../../core/decimal.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../../simulations/data/costing_dto.dart';
import '../../simulations/data/simulation_repository_impl.dart';
import '../../simulations/domain/simulation.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';
import 'product_datasource.dart';
import 'product_dto.dart';

const productEntity = 'product';

final class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(this._source, this._changes, this._signals);

  final ProductDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<ProductSummary>> list(ListQuery<ProductFilters> query) =>
      guardRead(_signals, () async {
        final page = await _source.list(query);
        return PageResult(
          page.items.map(toProductSummary).toList(),
          page.total,
        );
      });

  @override
  Future<Product> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toProduct(row);
  });

  @override
  Future<PageResult<CostChange>> costHistory(String id, int page) =>
      guardRead(_signals, () async {
        final found = await _source.costHistory(id, page);
        return PageResult(found.items.map(toCostChange).toList(), found.total);
      });

  @override
  Future<List<OriginatedProduct>> originatedFrom(String simulationId) =>
      guardRead(
        _signals,
        () async => [
          for (final row in await _source.originatedFrom(simulationId))
            toOriginated(row),
        ],
      );

  Future<String> _write(String function, Map<String, Object?> params) async {
    final id = await guardWrite(_signals, () => _source.call(function, params));
    _changes.publish(productEntity, id);
    return id;
  }

  @override
  Future<String> create(ProductInput input) => _write('create_product', {
    'p_product': productParams(input),
    'p_materials': productMaterialParams(input),
  });

  @override
  Future<String> createFromSimulation(
    RecordTarget source,
    ProductDetails details,
  ) async {
    final id = await _write('create_product_from_simulation', {
      'p_simulation_id': source.id,
      'p_version': source.version,
      'p_product': detailsParams(details),
    });
    // A simulação em análise foi aprovada junto.
    _changes.publish(simulationEntity, source.id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, ProductInput input) =>
      _write('update_product', {
        'p_id': target.id,
        'p_version': target.version,
        'p_product': productParams(input),
        'p_materials': productMaterialParams(input),
      });

  @override
  Future<String> recalculate(
    RecordTarget target,
    CostingSnapshot costing,
    Decimal? salePrice,
  ) => _write('recalculate_product', {
    'p_id': target.id,
    'p_version': target.version,
    'p_product': recalculationParams(costing, salePrice),
    'p_materials': costingMaterialParams(costing),
  });

  @override
  Future<String> setCost(RecordTarget target, Decimal unitCost) =>
      _write('set_product_cost', {
        'p_id': target.id,
        'p_version': target.version,
        'p_unit_cost': unitCost.value,
      });

  @override
  Future<void> setActive(RecordTarget target, {required bool isActive}) async {
    await guardWrite(
      _signals,
      () => _source.patch(target.id, target.version, {'is_active': isActive}),
    );
    _changes.publish(productEntity, target.id);
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () => _source.delete(id), op: Operation.delete);
    _changes.publish(productEntity, id);
  }
}
