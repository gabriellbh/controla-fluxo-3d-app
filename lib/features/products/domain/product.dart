/// Produto do catálogo em três grupos: comercial, dados técnicos e composição.
/// Porte de `entities.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/records.dart';
import '../../channels/domain/channel.dart';
import '../../simulations/domain/simulation.dart';

enum CostOrigin { simulation, manual, recalculation }

/// Canal de referência e taxas salvas no produto (RN-010-08).
typedef ProductFees = ({
  String channelId,
  String channelName,
  Decimal commission,
  Decimal tax,
  Decimal fixedFee,
  FixedFeeBasis? fixedFeeBasis,
  int? unitsPerOrder,
});

/// Sem composição, a linha não tem custo.
typedef TechnicalMaterial = ({
  String materialTypeId,
  String materialName,
  String? rollId,
  String? rollLabel,
  Decimal weight,
  Decimal? costPerKg,
});

/// Dados técnicos do lote: uma seção completa ou ausente.
final class TechnicalData {
  const TechnicalData({
    required this.printerId,
    required this.printerName,
    required this.pieces,
    required this.printMinutes,
    required this.preparationMinutes,
    required this.finishingMinutes,
    required this.assemblyMinutes,
    required this.failureRate,
    required this.extraCosts,
    required this.materials,
    this.extraCostsDescription,
  });

  final String printerId;
  final String printerName;
  final int pieces;
  final int printMinutes;
  final int preparationMinutes;
  final int finishingMinutes;
  final int assemblyMinutes;
  final Decimal failureRate;
  final Decimal extraCosts;
  final String? extraCostsDescription;
  final List<TechnicalMaterial> materials;
}

typedef CategoryRef = ({String id, String name});

typedef SimulationRef = ({String id, String name});

/// Um produto ainda não salvo: o que o formulário recebe ao partir de uma
/// simulação ou de uma cópia.
final class ProductSeed {
  const ProductSeed({
    required this.name,
    required this.isActive,
    required this.costOrigin,
    required this.unitCost,
    required this.salePrice,
    required this.fees,
    this.sku,
    this.description,
    this.notes,
    this.category,
    this.simulation,
    this.photoId,
    this.suggestedPrice,
    this.technical,
    this.costing,
  });

  final String name;
  final String? sku;
  final String? description;
  final String? notes;
  final CategoryRef? category;
  final bool isActive;
  final SimulationRef? simulation;
  final String? photoId;
  final CostOrigin costOrigin;
  final Decimal unitCost;
  final Decimal salePrice;
  final Decimal? suggestedPrice;
  final ProductFees fees;
  final TechnicalData? technical;

  /// A composição: presente, sempre explica o custo e traz os dados técnicos.
  final CostingSnapshot? costing;
}

/// Um produto salvo.
final class Product extends ProductSeed {
  const Product({
    required this.info,
    required super.name,
    required super.isActive,
    required super.costOrigin,
    required super.unitCost,
    required super.salePrice,
    required super.fees,
    super.sku,
    super.description,
    super.notes,
    super.category,
    super.simulation,
    super.photoId,
    super.suggestedPrice,
    super.technical,
    super.costing,
  });

  final RecordInfo info;
}
