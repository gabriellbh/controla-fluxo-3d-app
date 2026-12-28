import '../../../core/decimal.dart';
import '../../../core/records.dart';

/// Tipo oferecido nas escolhas de rolo e impressora.
typedef MaterialTypeOption = ({String id, String name});

/// Linha da lista de tipos.
final class MaterialTypeSummary {
  const MaterialTypeSummary({
    required this.id,
    required this.name,
    this.defaultCostPerKg,
    this.defaultCostUpdatedAt,
    this.activeRolls,
    this.archivedRolls,
  });

  final String id;
  final String name;

  /// Nulo é não informado; zero é um valor.
  final Decimal? defaultCostPerKg;
  final String? defaultCostUpdatedAt;

  /// Nulos quando o banco não devolve a contagem (PM7).
  final int? activeRolls;
  final int? archivedRolls;
}

final class MaterialType {
  const MaterialType({
    required this.info,
    required this.name,
    this.defaultCostPerKg,
    this.defaultCostUpdatedAt,
  });

  final RecordInfo info;
  final String name;
  final Decimal? defaultCostPerKg;
  final String? defaultCostUpdatedAt;
}

typedef MaterialTypeInput = ({String name, Decimal? defaultCostPerKg});
