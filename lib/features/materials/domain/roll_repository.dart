import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'roll.dart';

/// Toda falha sai como `AppError`.
abstract interface class RollRepository {
  Future<PageResult<RollSummary>> list(ListQuery<RollFilters> query);

  /// Os não arquivados, todos, mais recentes primeiro.
  Future<List<RollOption>> listActive();

  /// `notFound` quando não existe.
  Future<Roll> find(String id);

  Future<String> create(RollInput input);

  Future<String> update(RecordTarget target, RollInput input);

  Future<void> archive(RecordTarget target);

  Future<void> reactivate(RecordTarget target);

  Future<void> remove(String id);
}
