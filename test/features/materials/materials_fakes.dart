import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/materials/domain/material_type.dart';
import 'package:controla_fluxo_3d/features/materials/domain/material_type_repository.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll_repository.dart';

const _at = '2026-12-05T12:00:00+00:00';

String fakeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

RecordInfo _info(String id, int version) => RecordInfo(
  id: id,
  version: version,
  createdAt: _at,
  updatedAt: _at,
  createdBy: 'Ana',
  updatedBy: 'Ana',
);

typedef FakeType = ({String name, Decimal? cost, int version, String? costAt});
typedef FakeRoll = ({RollInput input, int version, bool archived, int order});

/// Banco em memória dos dois cadastros, com as recusas que o real faz.
class FakeMaterials {
  final changes = RecordChanges();
  final types = <String, FakeType>{};
  final rolls = <String, FakeRoll>{};

  /// Falha da próxima operação, de leitura ou de gravação.
  AppErrorCode? failRead;
  AppErrorCode? failWrite;

  /// Registros que o banco recusa excluir.
  final inUse = <String>{};
  int writes = 0;
  int _next = 0;

  late final MaterialTypeRepository typeRepository = _Types(this);
  late final RollRepository rollRepository = _Rolls(this);

  String addType(String name, [String? cost]) {
    final id = fakeId(++_next);
    types[id] = (
      name: name,
      cost: cost == null ? null : Decimal(cost),
      version: 1,
      costAt: cost == null ? null : _at,
    );
    return id;
  }

  String addRoll(
    String type, {
    String? brand,
    String? color,
    String weight = '1000.00',
    String price = '100.00',
    String shipping = '0.00',
    String? date,
    String? notes,
    bool archived = false,
  }) {
    final id = fakeId(++_next);
    rolls[id] = (
      input: (
        materialTypeId: type,
        brand: brand,
        color: color,
        netWeight: Decimal(weight),
        purchasePrice: Decimal(price),
        shippingCost: Decimal(shipping),
        purchaseDate: date,
        notes: notes,
      ),
      version: 1,
      archived: archived,
      order: _next,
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

  T _existing<T>(Map<String, T> table, String id) =>
      table[id] ?? (throw const AppError(AppErrorCode.notFound));

  void _check(int current, int expected) {
    if (current != expected) throw const AppError(AppErrorCode.conflict);
  }
}

PageResult<T> _page<T>(List<T> all, ListQuery<Object?> query) => PageResult(
  all.skip((query.page - 1) * query.size).take(query.size).toList(),
  all.length,
);

class _Types implements MaterialTypeRepository {
  _Types(this.db);

  final FakeMaterials db;

  List<String> _sorted() =>
      db.types.keys.toList()
        ..sort((a, b) => db.types[a]!.name.compareTo(db.types[b]!.name));

  int _count(String type, {required bool archived}) => db.rolls.values
      .where((r) => r.input.materialTypeId == type && r.archived == archived)
      .length;

  @override
  Future<PageResult<MaterialTypeSummary>> list(
    ListQuery<NoFilters> query,
  ) async {
    db._read();
    return _page([
      for (final id in _sorted())
        MaterialTypeSummary(
          id: id,
          name: db.types[id]!.name,
          defaultCostPerKg: db.types[id]!.cost,
          defaultCostUpdatedAt: db.types[id]!.costAt,
          activeRolls: _count(id, archived: false),
          archivedRolls: _count(id, archived: true),
        ),
    ], query);
  }

  @override
  Future<List<MaterialTypeSummary>> listWithCosts() async {
    db._read();
    return [
      for (final id in _sorted())
        MaterialTypeSummary(
          id: id,
          name: db.types[id]!.name,
          defaultCostPerKg: db.types[id]!.cost,
          defaultCostUpdatedAt: db.types[id]!.costAt,
        ),
    ];
  }

  @override
  Future<List<MaterialTypeOption>> options() async {
    db._read();
    return [for (final id in _sorted()) (id: id, name: db.types[id]!.name)];
  }

  @override
  Future<MaterialType> find(String id) async {
    db._read();
    final type = db._existing(db.types, id);
    return MaterialType(
      info: _info(id, type.version),
      name: type.name,
      defaultCostPerKg: type.cost,
      defaultCostUpdatedAt: type.costAt,
    );
  }

  void _unique(String name, [String? id]) {
    final taken = db.types.entries.any(
      (e) => e.key != id && e.value.name.toLowerCase() == name.toLowerCase(),
    );
    if (taken) throw const AppError(AppErrorCode.duplicate);
  }

  @override
  Future<String> create(MaterialTypeInput input) async {
    db._write();
    _unique(input.name);
    final id = db.addType(input.name, input.defaultCostPerKg?.value);
    db.changes.publish('materialType', id);
    return id;
  }

  void _put(RecordTarget target, String name, Decimal? cost) {
    final current = db._existing(db.types, target.id);
    db._check(current.version, target.version);
    db.types[target.id] = (
      name: name,
      cost: cost,
      version: current.version + 1,
      costAt: cost == null ? null : _at,
    );
    db.changes.publish('materialType', target.id);
  }

  @override
  Future<String> update(RecordTarget target, MaterialTypeInput input) async {
    db._write();
    _unique(input.name, target.id);
    _put(target, input.name, input.defaultCostPerKg);
    return target.id;
  }

  @override
  Future<void> setDefaultCost(RecordTarget target, Decimal cost) async {
    db._write();
    _put(target, db._existing(db.types, target.id).name, cost);
  }

  @override
  Future<void> remove(String id) async {
    db._write();
    db._existing(db.types, id);
    if (db.inUse.contains(id) ||
        db.rolls.values.any((r) => r.input.materialTypeId == id)) {
      throw const AppError(AppErrorCode.inUse);
    }
    db.types.remove(id);
    db.changes.publish('materialType', id);
  }
}

class _Rolls implements RollRepository {
  _Rolls(this.db);

  final FakeMaterials db;

  /// A última consulta da lista.
  ListQuery<RollFilters>? lastQuery;

  RollCost _cost(RollInput i) => (
    netWeight: i.netWeight,
    purchasePrice: i.purchasePrice,
    shippingCost: i.shippingCost,
  );

  @override
  Future<List<RollOption>> listActive() async {
    db._read();
    final ids = db.rolls.keys.where((id) => !db.rolls[id]!.archived).toList()
      ..sort((a, b) => db.rolls[b]!.order.compareTo(db.rolls[a]!.order));
    return [
      for (final id in ids)
        RollOption(
          id: id,
          materialTypeId: db.rolls[id]!.input.materialTypeId,
          materialName: db.types[db.rolls[id]!.input.materialTypeId]!.name,
          cost: _cost(db.rolls[id]!.input),
          brand: db.rolls[id]!.input.brand,
          color: db.rolls[id]!.input.color,
          purchaseDate: db.rolls[id]!.input.purchaseDate,
        ),
    ];
  }

  @override
  Future<PageResult<RollSummary>> list(ListQuery<RollFilters> query) async {
    db._read();
    lastQuery = query;
    final filters = query.filters;
    final ids =
        db.rolls.keys.where((id) {
          final roll = db.rolls[id]!;
          final i = roll.input;
          return (filters.status == RollStatus.all ||
                  roll.archived == (filters.status == RollStatus.archived)) &&
              (filters.type == null || filters.type!.id == i.materialTypeId) &&
              '${i.brand ?? ''} ${i.color ?? ''}'.toLowerCase().contains(
                query.search.toLowerCase(),
              );
        }).toList()..sort(
          (a, b) => db.rolls[b]!.order.compareTo(db.rolls[a]!.order),
        );
    return _page([
      for (final id in ids)
        RollSummary(
          id: id,
          materialName: db.types[db.rolls[id]!.input.materialTypeId]!.name,
          cost: _cost(db.rolls[id]!.input),
          createdAt: _at,
          isArchived: db.rolls[id]!.archived,
          brand: db.rolls[id]!.input.brand,
          color: db.rolls[id]!.input.color,
          purchaseDate: db.rolls[id]!.input.purchaseDate,
        ),
    ], query);
  }

  @override
  Future<Roll> find(String id) async {
    db._read();
    final roll = db._existing(db.rolls, id);
    final i = roll.input;
    final type = db.types[i.materialTypeId]!;
    return Roll(
      info: _info(id, roll.version),
      material: (
        id: i.materialTypeId,
        name: type.name,
        version: type.version,
        defaultCostPerKg: type.cost,
      ),
      cost: _cost(i),
      isArchived: roll.archived,
      brand: i.brand,
      color: i.color,
      purchaseDate: i.purchaseDate,
      notes: i.notes,
    );
  }

  void _reference(RollInput input) {
    if (!db.types.containsKey(input.materialTypeId)) {
      throw const AppError(AppErrorCode.missingReference);
    }
  }

  @override
  Future<String> create(RollInput input) async {
    db._write();
    _reference(input);
    final id = db.addRoll(input.materialTypeId);
    db.rolls[id] = (
      input: input,
      version: 1,
      archived: false,
      order: db.rolls[id]!.order,
    );
    db.changes.publish('roll', id);
    return id;
  }

  void _put(RecordTarget target, {RollInput? input, bool? archived}) {
    final current = db._existing(db.rolls, target.id);
    db._check(current.version, target.version);
    db.rolls[target.id] = (
      input: input ?? current.input,
      version: current.version + 1,
      archived: archived ?? current.archived,
      order: current.order,
    );
    db.changes.publish('roll', target.id);
  }

  @override
  Future<String> update(RecordTarget target, RollInput input) async {
    db._write();
    _reference(input);
    _put(target, input: input);
    return target.id;
  }

  @override
  Future<void> archive(RecordTarget target) async {
    db._write();
    _put(target, archived: true);
  }

  @override
  Future<void> reactivate(RecordTarget target) async {
    db._write();
    _put(target, archived: false);
  }

  @override
  Future<void> remove(String id) async {
    db._write();
    db._existing(db.rolls, id);
    if (db.inUse.contains(id)) throw const AppError(AppErrorCode.inUse);
    db.rolls.remove(id);
    db.changes.publish('roll', id);
  }
}
