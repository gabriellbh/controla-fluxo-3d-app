import '../../../core/errors/app_error.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../../core/session_signals.dart';
import '../../../infrastructure/supabase/record_access.dart';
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
  Future<void> approve(RecordTarget target) async {
    await guardWrite(
      _signals,
      () => _source.patch(target.id, target.version, {
        'status': simulationStatuses[SimulationStatus.approved],
      }),
    );
    _changes.publish(simulationEntity, target.id);
  }
}
