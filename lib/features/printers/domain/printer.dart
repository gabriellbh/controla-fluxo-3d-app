import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';

/// Linha da lista.
final class PrinterSummary {
  const PrinterSummary({
    required this.id,
    required this.name,
    required this.isDefault,
    required this.isArchived,
    this.manufacturer,
    this.model,
    this.purchasePrice,
    this.lifespanHours,
    this.defaultPower,
  });

  final String id;
  final String name;
  final String? manufacturer;
  final String? model;
  final Decimal? purchasePrice;

  /// Horas inteiras.
  final int? lifespanHours;
  final Decimal? defaultPower;
  final bool isDefault;
  final bool isArchived;
}

typedef MaterialPower = ({
  String materialTypeId,
  String materialName,
  Decimal power,
});

final class Printer {
  const Printer({
    required this.info,
    required this.name,
    required this.isDefault,
    required this.isArchived,
    required this.hasEstimatedPower,
    this.manufacturer,
    this.model,
    this.purchasePrice,
    this.lifespanHours,
    this.defaultPower,
    this.maxPower,
    this.standbyPower,
    this.maintenanceCostPerHour,
    this.notes,
    this.materialPowers = const [],
  });

  final RecordInfo info;
  final String name;
  final String? manufacturer;
  final String? model;
  final Decimal? purchasePrice;
  final int? lifespanHours;
  final Decimal? defaultPower;
  final Decimal? maxPower;
  final Decimal? standbyPower;
  final Decimal? maintenanceCostPerHour;
  final String? notes;
  final List<MaterialPower> materialPowers;
  final bool isDefault;
  final bool isArchived;
  final bool hasEstimatedPower;
}

/// O que o cálculo usa de uma impressora não arquivada.
final class PrinterOption {
  const PrinterOption({
    required this.id,
    required this.name,
    required this.isDefault,
    this.purchasePrice,
    this.lifespanHours,
    this.defaultPower,
    this.maintenanceCostPerHour,
    this.materialPowers = const [],
  });

  final String id;
  final String name;
  final bool isDefault;
  final Decimal? purchasePrice;
  final int? lifespanHours;
  final Decimal? defaultPower;
  final Decimal? maintenanceCostPerHour;
  final List<MaterialPower> materialPowers;
}

/// Tudo é enviado: o que vai nulo fica vazio.
typedef PrinterInput = ({
  String name,
  String? manufacturer,
  String? model,
  Decimal? purchasePrice,
  int? lifespanHours,
  Decimal? defaultPower,
  Decimal? maxPower,
  Decimal? standbyPower,
  Decimal? maintenanceCostPerHour,
  String? notes,
  List<({String materialTypeId, Decimal power})> materialPowers,
});

enum PrinterRegistration { all, complete, incomplete }

enum PrinterStatus { active, archived, all }

enum PrinterSort { nameAsc, nameDesc, powerAsc, powerDesc }

final class PrinterFilters implements ListFilters {
  const PrinterFilters({
    this.registration = PrinterRegistration.all,
    this.status = PrinterStatus.active,
    this.sort = PrinterSort.nameAsc,
  });

  final PrinterRegistration registration;
  final PrinterStatus status;
  final PrinterSort sort;

  /// A ordem e "ativas" não contam.
  @override
  int get activeCount =>
      (registration == PrinterRegistration.all ? 0 : 1) +
      (status == PrinterStatus.active ? 0 : 1);

  @override
  String get summary => [
    if (registration == PrinterRegistration.complete) 'completas',
    if (registration == PrinterRegistration.incomplete) 'incompletas',
    if (status == PrinterStatus.archived) 'arquivadas',
    if (status == PrinterStatus.all) 'ativas e arquivadas',
  ].join(', ');

  @override
  bool operator ==(Object other) =>
      other is PrinterFilters &&
      other.registration == registration &&
      other.status == status &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(registration, status, sort);
}
