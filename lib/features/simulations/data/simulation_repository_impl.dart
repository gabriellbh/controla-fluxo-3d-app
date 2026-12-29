import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../../../infrastructure/supabase/supabase_errors.dart';
import '../domain/initial_draft.dart';
import '../domain/simulation.dart';
import '../domain/simulation_repository.dart';
import 'simulation_datasource.dart';
import 'simulation_dto.dart';

const simulationEntity = 'simulation';

final class SimulationRepositoryImpl implements SimulationRepository {
  SimulationRepositoryImpl(this._source, this._changes, this._signals);

  final SimulationDatasource _source;
  final RecordChanges _changes;
  final SessionSignals _signals;

  @override
  Future<PageResult<SimulationSummary>> list(
    ListQuery<SimulationFilters> query,
  ) => guardRead(_signals, () async {
    final page = await _source.list(query);
    return PageResult(page.items.map(toSimulationSummary).toList(), page.total);
  });

  @override
  Future<Simulation> find(String id) => guardRead(_signals, () async {
    final row = await _source.find(id);
    if (row == null) throw const AppError(AppErrorCode.notFound);
    return toSimulation(row);
  });

  @override
  Future<LastMaterial?> lastMaterial() => guardRead(_signals, () async {
    final row = await _source.latestMaterial();
    final line = (row?['materials'] as List?)?.firstOrNull as Map?;
    return line == null
        ? null
        : (
            materialTypeId: line['material_type_id'] as String,
            rollId: line['filament_roll_id'] as String?,
          );
  });

  @override
  Future<String> create(SimulationSnapshot snapshot) async {
    final id = await guardWrite(
      _signals,
      () =>
          _source.create(simulationParams(snapshot), materialParams(snapshot)),
    );
    _changes.publish(simulationEntity, id);
    return id;
  }

  @override
  Future<List<Simulation>> findMany(List<String> ids) =>
      guardRead(_signals, () async {
        final found = {
          for (final row in await _source.findMany(ids))
            row['id'] as String: toSimulation(row),
        };
        return [for (final id in ids) ?found[id]];
      });

  @override
  Future<String> update(
    RecordTarget target,
    SimulationSnapshot snapshot,
  ) async {
    final id = await guardWrite(
      _signals,
      () => _source.update(
        target.id,
        target.version,
        simulationParams(snapshot),
        materialParams(snapshot),
      ),
    );
    _changes.publish(simulationEntity, id);
    return id;
  }

  @override
  Future<void> setStatus(RecordTarget target, SimulationStatus status) async {
    await guardWrite(
      _signals,
      () => _source.patch(target.id, target.version, {
        'status': simulationStatuses[status],
      }),
    );
    _changes.publish(simulationEntity, target.id);
  }

  @override
  Future<void> remove(String id) async {
    await guardWrite(_signals, () => _source.delete(id), op: Operation.delete);
    _changes.publish(simulationEntity, id);
  }
}
