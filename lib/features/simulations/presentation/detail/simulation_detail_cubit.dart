import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../domain/simulation.dart';
import '../../domain/simulation_repository.dart';

/// Uma simulação aberta e as ações sobre ela.
class SimulationDetailCubit extends RecordDetailCubit<Simulation>
    with SingleAction {
  SimulationDetailCubit({
    required super.id,
    required this._simulations,
    required super.changes,
  }) : super(read: () => _simulations.find(id), entity: 'simulation');

  final SimulationRepository _simulations;

  Future<ActionResult?> setStatus(
    Simulation simulation,
    SimulationStatus status,
  ) => act(() => _simulations.setStatus(simulation.info.target, status));

  Future<ActionResult?> remove(Simulation simulation) =>
      act(() => _simulations.remove(simulation.info.id));
}
