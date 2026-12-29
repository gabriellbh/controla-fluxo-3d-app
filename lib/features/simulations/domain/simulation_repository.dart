import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'initial_draft.dart';
import 'simulation.dart';

/// Toda falha sai como `AppError`.
abstract interface class SimulationRepository {
  /// Das mais recentes para as mais antigas.
  Future<PageResult<SimulationSummary>> list(
    ListQuery<SimulationFilters> query,
  );

  /// `notFound` quando não existe.
  Future<Simulation> find(String id);

  /// Primeiro material da simulação mais recente; `null` sem nenhuma.
  Future<LastMaterial?> lastMaterial();

  /// Simulação e materiais, juntos ou nada. Devolve o `id`.
  Future<String> create(SimulationSnapshot snapshot);

  Future<void> approve(RecordTarget target);
}
