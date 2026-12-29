import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer_repository.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer_rules.dart';

import '../materials/materials_fakes.dart';

const _at = '2026-12-05T12:00:00+00:00';

typedef FakePrinter = ({
  PrinterInput input,
  int version,
  bool isDefault,
  bool archived,
  bool estimated,
});

PrinterInput printerInput(
  String name, {
  String? manufacturer,
  String? model,
  String? price = '2400.00',
  int? hours = 6000,
  String? power = '80.00',
  String? max,
  String? standby,
  String? maintenance,
  String? notes,
  Map<String, String> powers = const {},
}) => (
  name: name,
  manufacturer: manufacturer,
  model: model,
  purchasePrice: price == null ? null : Decimal(price),
  lifespanHours: hours,
  defaultPower: power == null ? null : Decimal(power),
  maxPower: max == null ? null : Decimal(max),
  standbyPower: standby == null ? null : Decimal(standby),
  maintenanceCostPerHour: maintenance == null ? null : Decimal(maintenance),
  notes: notes,
  materialPowers: [
    for (final MapEntry(key: type, value: watts) in powers.entries)
      (materialTypeId: type, power: Decimal(watts)),
  ],
);

/// Impressoras em memória, sobre os mesmos tipos de [materials].
class FakePrinters implements PrinterRepository {
  FakePrinters(this.materials);

  final FakeMaterials materials;
  final printers = <String, FakePrinter>{};
  final inUse = <String>{};
  AppErrorCode? failRead;
  AppErrorCode? failWrite;
  int writes = 0;
  int _next = 0;

  RecordChanges get changes => materials.changes;

  String add(
    PrinterInput input, {
    bool isDefault = false,
    bool archived = false,
    bool estimated = false,
  }) {
    final id = fakeId(100 + ++_next);
    printers[id] = (
      input: input,
      version: 1,
      isDefault: isDefault,
      archived: archived,
      estimated: estimated,
    );
    return id;
  }

  @override
  Future<List<ArchivableOption>> listOptions() async {
    _read();
    return [
      for (final MapEntry(key: id, value: p) in printers.entries)
        (id: id, name: p.input.name, isArchived: p.archived),
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<PrinterOption>> listActive() async {
    _read();
    return [
      for (final MapEntry(key: id, value: p) in printers.entries)
        if (!p.archived)
          PrinterOption(
            id: id,
            name: p.input.name,
            isDefault: p.isDefault,
            purchasePrice: p.input.purchasePrice,
            lifespanHours: p.input.lifespanHours,
            defaultPower: p.input.defaultPower,
            maintenanceCostPerHour: p.input.maintenanceCostPerHour,
            materialPowers: [
              for (final power in p.input.materialPowers)
                (
                  materialTypeId: power.materialTypeId,
                  materialName: materials.types[power.materialTypeId]!.name,
                  power: power.power,
                ),
            ],
          ),
    ]..sort((a, b) => a.name.compareTo(b.name));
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

  FakePrinter _existing(String id) =>
      printers[id] ?? (throw const AppError(AppErrorCode.notFound));

  FakePrinter _current(RecordTarget target) {
    final printer = _existing(target.id);
    if (printer.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    return printer;
  }

  void _unique(String name, [String? id]) {
    if (printers.entries.any(
      (e) =>
          e.key != id &&
          !e.value.archived &&
          e.value.input.name.toLowerCase() == name.toLowerCase(),
    )) {
      throw const AppError(AppErrorCode.duplicate);
    }
  }

  void _references(PrinterInput input) {
    if (input.materialPowers.any(
      (p) => !materials.types.containsKey(p.materialTypeId),
    )) {
      throw const AppError(AppErrorCode.missingReference);
    }
  }

  bool _complete(PrinterInput i) => missingForSimulation(
    purchasePrice: i.purchasePrice,
    lifespanHours: i.lifespanHours,
    defaultPower: i.defaultPower,
  ).isEmpty;

  ListQuery<PrinterFilters>? lastQuery;

  @override
  Future<PageResult<PrinterSummary>> list(
    ListQuery<PrinterFilters> query,
  ) async {
    _read();
    lastQuery = query;
    final f = query.filters;
    final ids =
        printers.keys.where((id) {
          final p = printers[id]!;
          final i = p.input;
          return (f.status == PrinterStatus.all ||
                  p.archived == (f.status == PrinterStatus.archived)) &&
              (f.registration == PrinterRegistration.all ||
                  _complete(i) ==
                      (f.registration == PrinterRegistration.complete)) &&
              '${i.name} ${i.manufacturer ?? ''} ${i.model ?? ''}'
                  .toLowerCase()
                  .contains(query.search.toLowerCase());
        }).toList()..sort((a, b) {
          final (x, y) = (printers[a]!.input, printers[b]!.input);
          return switch (f.sort) {
            PrinterSort.nameAsc => x.name.compareTo(y.name),
            PrinterSort.nameDesc => y.name.compareTo(x.name),
            PrinterSort.powerAsc => compareDecimals(
              x.defaultPower!,
              y.defaultPower!,
            ),
            PrinterSort.powerDesc => compareDecimals(
              y.defaultPower!,
              x.defaultPower!,
            ),
          };
        });
    return PageResult([
      for (final id in ids.skip((query.page - 1) * query.size).take(query.size))
        PrinterSummary(
          id: id,
          name: printers[id]!.input.name,
          manufacturer: printers[id]!.input.manufacturer,
          model: printers[id]!.input.model,
          purchasePrice: printers[id]!.input.purchasePrice,
          lifespanHours: printers[id]!.input.lifespanHours,
          defaultPower: printers[id]!.input.defaultPower,
          isDefault: printers[id]!.isDefault,
          isArchived: printers[id]!.archived,
        ),
    ], ids.length);
  }

  @override
  Future<PrinterSummary?> findDefault() async {
    _read();
    final id = printers.keys.where((id) => printers[id]!.isDefault).firstOrNull;
    if (id == null) return null;
    final p = printers[id]!;
    return PrinterSummary(
      id: id,
      name: p.input.name,
      purchasePrice: p.input.purchasePrice,
      lifespanHours: p.input.lifespanHours,
      defaultPower: p.input.defaultPower,
      isDefault: true,
      isArchived: p.archived,
    );
  }

  @override
  Future<Printer> find(String id) async {
    _read();
    final p = _existing(id);
    final i = p.input;
    return Printer(
      info: RecordInfo(
        id: id,
        version: p.version,
        createdAt: _at,
        updatedAt: _at,
        createdBy: 'Ana',
        updatedBy: 'Ana',
      ),
      name: i.name,
      manufacturer: i.manufacturer,
      model: i.model,
      purchasePrice: i.purchasePrice,
      lifespanHours: i.lifespanHours,
      defaultPower: i.defaultPower,
      maxPower: i.maxPower,
      standbyPower: i.standbyPower,
      maintenanceCostPerHour: i.maintenanceCostPerHour,
      notes: i.notes,
      materialPowers: [
        for (final item in i.materialPowers)
          (
            materialTypeId: item.materialTypeId,
            materialName: materials.types[item.materialTypeId]!.name,
            power: item.power,
          ),
      ],
      isDefault: p.isDefault,
      isArchived: p.archived,
      hasEstimatedPower: p.estimated,
    );
  }

  @override
  Future<String> create(PrinterInput input) async {
    _write();
    _unique(input.name);
    _references(input);
    final id = add(input);
    changes.publish('printer', id);
    return id;
  }

  void _put(String id, {PrinterInput? input, bool? isDefault, bool? archived}) {
    final p = _existing(id);
    printers[id] = (
      input: input ?? p.input,
      version: p.version + 1,
      isDefault: isDefault ?? p.isDefault,
      archived: archived ?? p.archived,
      estimated: p.estimated,
    );
  }

  @override
  Future<String> update(RecordTarget target, PrinterInput input) async {
    _write();
    _current(target);
    _unique(input.name, target.id);
    _references(input);
    _put(target.id, input: input);
    changes.publish('printer', target.id);
    return target.id;
  }

  @override
  Future<void> setDefault(RecordTarget target) async {
    _write();
    _current(target);
    for (final id in printers.keys.toList()) {
      if (printers[id]!.isDefault) _put(id, isDefault: false);
    }
    _put(target.id, isDefault: true);
    changes.publishAll('printer');
  }

  @override
  Future<void> archive(RecordTarget target) async {
    _write();
    _current(target);
    _put(target.id, archived: true, isDefault: false);
    changes.publish('printer', target.id);
  }

  @override
  Future<void> reactivate(RecordTarget target) async {
    _write();
    final p = _current(target);
    _unique(p.input.name, target.id);
    _put(target.id, archived: false);
    changes.publish('printer', target.id);
  }

  @override
  Future<void> remove(String id) async {
    _write();
    _existing(id);
    if (inUse.contains(id)) throw const AppError(AppErrorCode.inUse);
    printers.remove(id);
    changes.publish('printer', id);
  }

  @override
  Future<int> countIncomplete() async {
    _read();
    return printers.values
        .where((p) => !p.archived && !_complete(p.input))
        .length;
  }
}
