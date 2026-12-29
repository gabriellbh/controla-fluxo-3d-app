import '../../../core/page_result.dart';
import '../../../core/records.dart';
import 'initial_draft.dart';
import 'simulation.dart';

/// Toda falha sai como `AppError`.
abstract interface class SimulationRepository {
  /// Na ordem pedida nos filtros; o padrão é das mais recentes.
  Future<PageResult<SimulationSummary>> list(
    ListQuery<SimulationFilters> query,
  );

  /// `notFound` quando não existe.
  Future<Simulation> find(String id);

  /// Primeiro material da simulação mais recente; `null` sem nenhuma.
  Future<LastMaterial?> lastMaterial();

  /// Simulação e materiais, juntos ou nada. Devolve o `id`.
  Future<String> create(SimulationSnapshot snapshot);

  /// Na ordem pedida, sem as que não existem.
  Future<List<Simulation>> findMany(List<String> ids);

  /// Substitui os dados e os materiais. A situação é mantida.
  Future<String> update(RecordTarget target, SimulationSnapshot snapshot);

  Future<void> setStatus(RecordTarget target, SimulationStatus status);

  Future<void> remove(String id);
}
