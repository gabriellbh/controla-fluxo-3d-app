import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../simulations/domain/simulation.dart';
import 'product.dart';

/// Toda falha sai como `AppError`.
abstract interface class ProductRepository {
  /// Na ordem pedida nos filtros; a busca é por nome ou SKU.
  Future<PageResult<ProductSummary>> list(ListQuery<ProductFilters> query);

  /// `notFound` quando não existe.
  Future<Product> find(String id);

  /// Das mais recentes, 20 por vez.
  Future<PageResult<CostChange>> costHistory(String id, int page);

  Future<List<OriginatedProduct>> originatedFrom(String simulationId);

  /// Manual ou cópia: produto e materiais, juntos ou nada. Devolve o `id`.
  Future<String> create(ProductInput input);

  /// O banco copia o retrato da versão aberta e aprova a simulação.
  Future<String> createFromSimulation(
    RecordTarget source,
    ProductDetails details,
  );

  Future<String> update(RecordTarget target, ProductInput input);

  /// [salePrice] nulo mantém o preço padrão.
  Future<String> recalculate(
    RecordTarget target,
    CostingSnapshot costing,
    Decimal? salePrice,
  );

  Future<String> setCost(RecordTarget target, Decimal unitCost);

  Future<void> setActive(RecordTarget target, {required bool isActive});

  /// `inUse` quando o produto tem venda.
  Future<void> remove(String id);
}
