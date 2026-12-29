import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';

/// O que o custo de um rolo usa. Peso em gramas, sem o carretel.
typedef RollCost = ({
  Decimal netWeight,
  Decimal purchasePrice,
  Decimal shippingCost,
});

/// Linha da lista de rolos.
final class RollSummary {
  const RollSummary({
    required this.id,
    required this.materialName,
    required this.cost,
    required this.createdAt,
    required this.isArchived,
    this.brand,
    this.color,
    this.purchaseDate,
  });

  final String id;
  final String materialName;
  final RollCost cost;
  final String createdAt;
  final bool isArchived;
  final String? brand;
  final String? color;

  /// Como `2026-12-23`.
  final String? purchaseDate;
}

/// Rolo não arquivado oferecido na simulação.
final class RollOption {
  const RollOption({
    required this.id,
    required this.materialTypeId,
    required this.materialName,
    required this.cost,
    this.brand,
    this.color,
    this.purchaseDate,
  });

  final String id;
  final String materialTypeId;
  final String materialName;
  final RollCost cost;
  final String? brand;
  final String? color;
  final String? purchaseDate;
}

/// Tipo lido junto com o rolo, para copiar o custo sem sobrescrever.
typedef RollMaterial = ({
  String id,
  String name,
  int version,
  Decimal? defaultCostPerKg,
});

final class Roll {
  const Roll({
    required this.info,
    required this.material,
    required this.cost,
    required this.isArchived,
    this.brand,
    this.color,
    this.purchaseDate,
    this.notes,
  });

  final RecordInfo info;
  final RollMaterial material;
  final RollCost cost;
  final bool isArchived;
  final String? brand;
  final String? color;
  final String? purchaseDate;
  final String? notes;
}

typedef RollInput = ({
  String materialTypeId,
  String? brand,
  String? color,
  Decimal netWeight,
  Decimal purchasePrice,
  Decimal shippingCost,
  String? purchaseDate,
  String? notes,
});

enum RollStatus { active, archived, all }

enum RollSort { newest, costAsc, costDesc, purchaseNewest, purchaseOldest }

final class RollFilters implements ListFilters {
  const RollFilters({
    this.type,
    this.status = RollStatus.active,
    this.sort = RollSort.newest,
  });

  final ({String id, String name})? type;
  final RollStatus status;
  final RollSort sort;

  /// A ordem e "ativos" não contam (RF-M005-02).
  @override
  int get activeCount =>
      (type == null ? 0 : 1) + (status == RollStatus.active ? 0 : 1);

  @override
  String get summary => [
    if (type != null) 'tipo ${type!.name}',
    if (status == RollStatus.archived) 'arquivados',
    if (status == RollStatus.all) 'ativos e arquivados',
  ].join(', ');

  @override
  bool operator ==(Object other) =>
      other is RollFilters &&
      other.type == type &&
      other.status == status &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(type, status, sort);
}
