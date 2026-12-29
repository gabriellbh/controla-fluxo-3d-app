import '../../../core/decimal.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/material_type.dart';
import '../domain/material_type_repository.dart';
import 'material_type_datasource.dart';
import 'material_type_dto.dart';

const materialTypeEntity = 'materialType';

final class MaterialTypeRepositoryImpl implements MaterialTypeRepository {
  MaterialTypeRepositoryImpl(this._source, this._changes, this._signals);

  final MaterialTypeDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<MaterialTypeSummary>> list(ListQuery<NoFilters> query) =>
      guardRead(_signals, () async {
        final page = await _source.list(query.page, query.size, query.search);
        return PageResult(
          page.items.map(toMaterialTypeSummary).toList(),
          page.total,
        );
      });

  @override
  Future<List<MaterialTypeSummary>> listWithCosts() => guardRead(
    _signals,
    () async =>
        (await _source.listWithCosts()).map(toMaterialTypeSummary).toList(),
  );

  @override
  Future<List<MaterialTypeOption>> options() => guardRead(
    _signals,
    () async => [
      for (final row in await _source.options())
        (id: row['id'] as String, name: row['name'] as String),
    ],
  );

  @override
  Future<MaterialType> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toMaterialType(row);
  });

  @override
  Future<String> create(MaterialTypeInput input) async {
    final id = await guardWrite(
      _signals,
      () => _source.insert(materialTypeValues(input)),
    );
    _changes.publish(materialTypeEntity, id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, MaterialTypeInput input) =>
      _write(target, materialTypeValues(input));

  @override
  Future<void> setDefaultCost(RecordTarget target, Decimal cost) =>
      _write(target, {'default_cost_per_kg': cost.value});

  Future<String> _write(
    RecordTarget target,
    Map<String, Object?> values,
  ) async {
    await guardWrite(
      _signals,
      () => _source.update(target.id, target.version, values),
    );
    _changes.publish(materialTypeEntity, target.id);
    return target.id;
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () async {
      if (!await _source.delete(id)) {
        throw const AppError(AppErrorCode.notFound);
      }
    }, op: Operation.delete);
    _changes.publish(materialTypeEntity, id);
  }
}
