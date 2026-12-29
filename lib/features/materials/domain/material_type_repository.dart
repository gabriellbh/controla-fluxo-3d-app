import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'material_type.dart';

final class NoFilters implements ListFilters {
  const NoFilters();

  @override
  int get activeCount => 0;

  @override
  String get summary => '';
}

/// Toda falha sai como `AppError`.
abstract interface class MaterialTypeRepository {
  Future<PageResult<MaterialTypeSummary>> list(ListQuery<NoFilters> query);

  /// Todos, por nome, para as escolhas.
  Future<List<MaterialTypeOption>> options();

  /// Todos, por nome, com o custo padrão.
  Future<List<MaterialTypeSummary>> listWithCosts();

  /// `notFound` quando não existe.
  Future<MaterialType> find(String id);

  Future<String> create(MaterialTypeInput input);

  Future<String> update(RecordTarget target, MaterialTypeInput input);

  /// Só o custo, com a versão do tipo que a pessoa viu.
  Future<void> setDefaultCost(RecordTarget target, Decimal cost);

  Future<void> remove(String id);
}
