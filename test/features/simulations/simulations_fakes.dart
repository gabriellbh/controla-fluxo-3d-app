import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/initial_draft.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation_repository.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';

import '../materials/materials_fakes.dart';
import 'simulation_fixtures.dart';

/// O retrato do exemplo da 007, ou de uma variação dele.
SimulationSnapshot exampleSnapshot({
  String name = 'Suporte de fone',
  SimulationStatus status = SimulationStatus.underReview,
  String? description,
  String? notes,
  SimulationDraft? current,
  SimulationSources? from,
}) {
  final values = current ?? draft();
  return toSnapshot(
    (
      name: name,
      description: description,
      notes: notes,
      extraCostsDescription: null,
      status: status,
    ),
    values,
    simulate(values, from ?? sources()),
  )!;
}

/// Simulações em memória.
class FakeSimulations implements SimulationRepository {
  FakeSimulations([RecordChanges? changes])
    : changes = changes ?? RecordChanges();

  final RecordChanges changes;
  final records = <String, Simulation>{};
  final created = <SimulationSnapshot>[];
  AppErrorCode? failRead;
  AppErrorCode? failWrite;
  LastMaterial? last;
  int writes = 0;
  int _next = 0;

  String add(
    SimulationSnapshot snapshot, {
    String createdAt = '2026-12-22T12:00:00+00:00',
    String author = 'Ana',
  }) {
    final id = fakeId(300 + ++_next);
    records[id] = Simulation(
      info: RecordInfo(
        id: id,
        version: 1,
        createdAt: createdAt,
        updatedAt: createdAt,
        createdBy: author,
        updatedBy: author,
      ),
      snapshot: snapshot,
    );
    return id;
  }

  void _read() {
    final code = failRead;
    if (code != null) throw AppError(code);
  }

  void _write() {
    writes++;
    final code = failWrite;
    if (code != null) throw AppError(code);
  }

  @override
  Future<PageResult<SimulationSummary>> list(
    ListQuery<SimulationFilters> query,
  ) async {
    _read();
    final sorted = records.values.toList()
      ..sort((a, b) => b.info.createdAt.compareTo(a.info.createdAt));
    return PageResult([
      for (final item
          in sorted.skip((query.page - 1) * query.size).take(query.size))
        SimulationSummary(
          id: item.info.id,
          name: item.snapshot.details.name,
          createdAt: item.info.createdAt,
          status: item.snapshot.details.status,
          unitCost: item.snapshot.costing.cost.unitCost,
          suggestedPrice: item.snapshot.costing.quote.suggested.price,
          printerName: item.snapshot.costing.printerName,
          channelName: item.snapshot.costing.channelName,
          pieces: item.snapshot.costing.pieces,
          netMargin: item.snapshot.costing.quote.suggested.netMargin,
        ),
    ], sorted.length);
  }

  @override
  Future<Simulation> find(String id) async {
    _read();
    return records[id] ?? (throw const AppError(AppErrorCode.notFound));
  }

  @override
  Future<LastMaterial?> lastMaterial() async {
    _read();
    return last;
  }

  @override
  Future<String> create(SimulationSnapshot snapshot) async {
    _write();
    created.add(snapshot);
    final id = add(snapshot, createdAt: '2026-12-29T12:00:00+00:00');
    changes.publish('simulation', id);
    return id;
  }

  @override
  Future<void> approve(RecordTarget target) async {
    _write();
    final current = records[target.id];
    if (current == null) throw const AppError(AppErrorCode.notFound);
    if (current.info.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    final details = current.snapshot.details;
    records[target.id] = Simulation(
      info: RecordInfo(
        id: target.id,
        version: target.version + 1,
        createdAt: current.info.createdAt,
        updatedAt: '2026-12-29T13:00:00+00:00',
        createdBy: current.info.createdBy,
        updatedBy: 'Bia',
      ),
      snapshot: SimulationSnapshot(
        details: (
          name: details.name,
          description: details.description,
          notes: details.notes,
          extraCostsDescription: details.extraCostsDescription,
          status: SimulationStatus.approved,
        ),
        costing: current.snapshot.costing,
      ),
    );
    changes.publish('simulation', target.id);
  }
}
