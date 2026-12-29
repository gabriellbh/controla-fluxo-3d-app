import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/roll.dart';
import '../domain/roll_repository.dart';
import 'roll_datasource.dart';
import 'roll_dto.dart';

const rollEntity = 'roll';

final class RollRepositoryImpl implements RollRepository {
  RollRepositoryImpl(this._source, this._changes, this._signals);

  final RollDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<RollSummary>> list(ListQuery<RollFilters> query) =>
      guardRead(_signals, () async {
        final page = await _source.list(query);
        return PageResult(page.items.map(toRollSummary).toList(), page.total);
      });

  @override
  Future<List<RollOption>> listActive() => guardRead(
    _signals,
    () async => (await _source.listActive()).map(toRollOption).toList(),
  );

  @override
  Future<Roll> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toRoll(row);
  });

  @override
  Future<String> create(RollInput input) async {
    final id = await guardWrite(
      _signals,
      () => _source.insert(rollValues(input)),
    );
    _changes.publish(rollEntity, id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, RollInput input) =>
      _write(target, rollValues(input));

  @override
  Future<void> archive(RecordTarget target) =>
      _write(target, {'is_archived': true});

  @override
  Future<void> reactivate(RecordTarget target) =>
      _write(target, {'is_archived': false});

  Future<String> _write(
    RecordTarget target,
    Map<String, Object?> values,
  ) async {
    await guardWrite(
      _signals,
      () => _source.update(target.id, target.version, values),
    );
    _changes.publish(rollEntity, target.id);
    return target.id;
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () async {
      if (!await _source.delete(id)) {
        throw const AppError(AppErrorCode.notFound);
      }
    }, op: Operation.delete);
    _changes.publish(rollEntity, id);
  }
}
