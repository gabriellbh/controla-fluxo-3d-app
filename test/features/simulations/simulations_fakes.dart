import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/core/sao_paulo.dart';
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

  /// Os pedidos de lista, na ordem.
  final queries = <ListQuery<SimulationFilters>>[];

  @override
  Future<PageResult<SimulationSummary>> list(
    ListQuery<SimulationFilters> query,
  ) async {
    queries.add(query);
    _read();
    final found = records.values.where((item) => _matches(item, query)).toList()
      ..sort((a, b) => _compare(a, b, query.filters.sort));
    return PageResult([
      for (final item
          in found.skip((query.page - 1) * query.size).take(query.size))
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
    ], found.length);
  }

  bool _matches(Simulation item, ListQuery<SimulationFilters> query) {
    final filters = query.filters;
    final costing = item.snapshot.costing;
    final day = todayInSaoPaulo(() => DateTime.parse(item.info.createdAt));
    return item.snapshot.details.name.toLowerCase().contains(
          query.search.toLowerCase(),
        ) &&
        (filters.status == null ||
            item.snapshot.details.status == filters.status) &&
        (filters.printer == null || costing.printerId == filters.printer!.id) &&
        (filters.channel == null || costing.channelId == filters.channel!.id) &&
        (filters.materialType == null ||
            costing.materials.any(
              (line) => line.materialTypeId == filters.materialType!.id,
            )) &&
        (filters.from == null || day.compareTo(filters.from!) >= 0) &&
        (filters.to == null || day.compareTo(filters.to!) <= 0);
  }

  int _compare(Simulation a, Simulation b, SimulationSort sort) {
    final one = a.snapshot.costing;
    final other = b.snapshot.costing;
    return switch (sort) {
      SimulationSort.newest => b.info.createdAt.compareTo(a.info.createdAt),
      SimulationSort.name => a.snapshot.details.name.compareTo(
        b.snapshot.details.name,
      ),
      SimulationSort.costAsc => compareDecimals(
        one.cost.unitCost,
        other.cost.unitCost,
      ),
      SimulationSort.priceDesc => compareDecimals(
        other.quote.suggested.price,
        one.quote.suggested.price,
      ),
      SimulationSort.marginDesc => compareDecimals(
        other.quote.suggested.netMargin ?? Decimal('-999999'),
        one.quote.suggested.netMargin ?? Decimal('-999999'),
      ),
    };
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
  Future<List<Simulation>> findMany(List<String> ids) async {
    _read();
    return [for (final id in ids) ?records[id]];
  }

  Simulation _current(RecordTarget target) {
    final current = records[target.id];
    if (current == null) throw const AppError(AppErrorCode.notFound);
    if (current.info.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    return current;
  }

  void _replace(Simulation current, SimulationSnapshot snapshot) {
    final info = current.info;
    records[info.id] = Simulation(
      info: RecordInfo(
        id: info.id,
        version: info.version + 1,
        createdAt: info.createdAt,
        updatedAt: '2026-12-29T13:00:00+00:00',
        createdBy: info.createdBy,
        updatedBy: 'Bia',
      ),
      snapshot: snapshot,
    );
    changes.publish('simulation', info.id);
  }

  SimulationSnapshot _with(
    SimulationSnapshot snapshot,
    SimulationStatus status,
  ) => SimulationSnapshot(
    details: (
      name: snapshot.details.name,
      description: snapshot.details.description,
      notes: snapshot.details.notes,
      extraCostsDescription: snapshot.details.extraCostsDescription,
      status: status,
    ),
    costing: snapshot.costing,
  );

  @override
  Future<String> update(
    RecordTarget target,
    SimulationSnapshot snapshot,
  ) async {
    _write();
    final current = _current(target);
    _replace(current, _with(snapshot, current.snapshot.details.status));
    return target.id;
  }

  @override
  Future<void> setStatus(RecordTarget target, SimulationStatus status) async {
    _write();
    final current = _current(target);
    _replace(current, _with(current.snapshot, status));
  }

  @override
  Future<void> remove(String id) async {
    _write();
    if (records.remove(id) == null) {
      throw const AppError(AppErrorCode.notFound);
    }
    changes.publish('simulation', id);
  }
}
