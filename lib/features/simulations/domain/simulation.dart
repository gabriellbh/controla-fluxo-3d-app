/// Rascunho, fontes, cálculo e retrato da simulação. Porte de `entities.ts` do
/// web, sem os valores salvos, que são da M009.
library;

import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';
import '../../channels/domain/channel.dart';
import '../../materials/domain/material_type.dart';
import '../../materials/domain/roll.dart';
import '../../pricing/domain/pricing.dart';
import '../../printers/domain/printer.dart';
import '../../settings/domain/settings.dart';
import '../../settings/domain/settings_rules.dart';

/// Valor informado nesta simulação. Sem ajuste (`null`), vale a sugestão; com
/// ele, vale [value], inclusive vazio ou inválido (`null`).
final class Adjustment<T> {
  const Adjustment(this.value);

  final T? value;

  @override
  bool operator ==(Object other) =>
      other is Adjustment<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Adjustment($value)';
}

typedef MaterialDraft = ({
  String? materialTypeId,

  /// `null` usa o custo padrão do tipo.
  String? rollId,
  Decimal? weight,
});

/// O que a pessoa preencheu. `null` é não informado, nunca zero.
final class SimulationDraft {
  const SimulationDraft({
    required this.printerId,
    required this.pieces,
    required this.printMinutes,
    required this.materials,
    required this.preparationMinutes,
    required this.finishingMinutes,
    required this.assemblyMinutes,
    required this.extraCosts,
    required this.channelId,
    required this.unitsPerOrder,
    required this.priceMode,
    this.averagePower,
    this.failureRate,
    this.packaging,
    this.commission,
    this.tax,
    this.fixedFee,
    this.fixedFeeBasis,
    this.margin,
    this.markup,
  });

  final String? printerId;
  final int? pieces;
  final int? printMinutes;
  final List<MaterialDraft> materials;
  final Adjustment<Decimal>? averagePower;
  final int? preparationMinutes;
  final int? finishingMinutes;
  final int? assemblyMinutes;
  final Adjustment<Decimal>? failureRate;
  final Adjustment<Decimal>? packaging;
  final Decimal? extraCosts;
  final String? channelId;
  final Adjustment<Decimal>? commission;
  final Adjustment<Decimal>? tax;
  final Adjustment<Decimal>? fixedFee;
  final Adjustment<FixedFeeBasis>? fixedFeeBasis;
  final int? unitsPerOrder;
  final PriceMode priceMode;
  final Adjustment<Decimal>? margin;
  final Decimal? markup;
}

/// Os cadastros ativos e os parâmetros, como foram lidos.
final class SimulationSources {
  const SimulationSources({
    required this.printers,
    required this.materialTypes,
    required this.rolls,
    required this.channels,
    required this.settings,
  });

  final List<PrinterOption> printers;
  final List<MaterialTypeSummary> materialTypes;
  final List<RollOption> rolls;
  final List<ChannelSummary> channels;
  final Settings settings;
}

/// Onde falta um cadastro, ou onde o escolhido deixou de estar disponível.
sealed class SourceField {
  const SourceField();
}

final class PrinterSource extends SourceField {
  const PrinterSource();
}

final class ChannelSource extends SourceField {
  const ChannelSource();
}

/// Campo de uma linha de material.
sealed class LineSource extends SourceField {
  const LineSource(this.index);

  final int index;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is LineSource &&
      other.index == index;

  @override
  int get hashCode => Object.hash(runtimeType, index);
}

final class MaterialTypeSource extends LineSource {
  const MaterialTypeSource(super.index);
}

final class MaterialRollSource extends LineSource {
  const MaterialRollSource(super.index);
}

sealed class SimulationIssue {
  const SimulationIssue();
}

/// Recusado pelo motor.
final class CalculationIssue extends SimulationIssue {
  const CalculationIssue(this.field, this.reason);

  final PricingField field;
  final IssueReason reason;

  @override
  bool operator ==(Object other) =>
      other is CalculationIssue &&
      other.field == field &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(field, reason);
}

/// [unavailable]: havia uma escolha, e o item sumiu ou foi arquivado.
final class SourceIssue extends SimulationIssue {
  const SourceIssue(this.field, {required this.unavailable});

  final SourceField field;
  final bool unavailable;

  @override
  bool operator ==(Object other) =>
      other is SourceIssue &&
      other.field == field &&
      other.unavailable == unavailable;

  @override
  int get hashCode => Object.hash(field, unavailable);
}

typedef Suggestions = ({
  Decimal? averagePower,
  Decimal failureRate,
  Decimal? packaging,
  Decimal? commission,
  Decimal? tax,
  Decimal? fixedFee,
  FixedFeeBasis? fixedFeeBasis,
  Decimal? margin,
});

typedef RollChoice = ({String id, String label});

typedef MaterialCalculation = ({
  MaterialTypeOption? type,
  RollChoice? roll,
  Decimal? costPerKg,

  /// Para exibição, ao lado da escolha.
  Decimal? costPerGram,
  Decimal? cost,
});

final class Calculation {
  const Calculation({
    required this.printer,
    required this.channel,
    required this.suggestions,
    required this.materials,
    required this.totalWeight,
    required this.maintenance,
    required this.batch,
    required this.terms,
    required this.cost,
    required this.quote,
    required this.costIssues,
    required this.priceIssues,
    required this.rulesVersion,
  });

  final PrinterOption? printer;
  final ChannelSummary? channel;
  final Suggestions suggestions;
  final List<MaterialCalculation> materials;

  /// `null` se algum peso faltar.
  final Decimal? totalWeight;
  final ResolvedMaintenance? maintenance;

  /// Os valores que valem.
  final BatchInput batch;
  final SaleTerms terms;
  final BatchCost? cost;
  final PriceQuote? quote;
  final List<SimulationIssue> costIssues;
  final List<SimulationIssue> priceIssues;
  final int rulesVersion;
}

/// Os únicos campos que o banco aceita marcar, na ordem do web.
enum AdjustedField {
  averagePower,
  packaging,
  failureRate,
  commission,
  tax,
  fixedFee,
  fixedFeeBasis,
  margin,
}

enum SimulationStatus { underReview, approved }

/// O que se escreve ao salvar, além do que entra no cálculo.
typedef SimulationDetails = ({
  String name,
  String? description,
  String? notes,
  String? extraCostsDescription,
  SimulationStatus status,
});

typedef SnapshotMaterial = ({
  String materialTypeId,
  String materialName,
  String? rollId,
  String? rollLabel,
  Decimal weight,
  Decimal costPerKg,
});

/// Retrato de custo completo: não depende de cadastro para ser lido
/// (RN-008-05). Os produtos da M010 guardam o mesmo.
final class CostingSnapshot {
  const CostingSnapshot({
    required this.printerId,
    required this.printerName,
    required this.pieces,
    required this.printMinutes,
    required this.averagePower,
    required this.energyTariff,
    required this.printerPrice,
    required this.printerLifespanHours,
    required this.maintenanceCostPerHour,
    required this.maintenanceSource,
    required this.preparationMinutes,
    required this.finishingMinutes,
    required this.assemblyMinutes,
    required this.laborCostPerHour,
    required this.failureRate,
    required this.packagingPerPiece,
    required this.extraCosts,
    required this.channelId,
    required this.channelName,
    required this.commission,
    required this.tax,
    required this.fixedFee,
    required this.fixedFeeBasis,
    required this.unitsPerOrder,
    required this.priceMode,
    required this.margin,
    required this.markup,
    required this.adjustedFields,
    required this.rulesVersion,
    required this.materials,
    required this.totalWeight,
    required this.cost,
    required this.quote,
  });

  final String printerId;
  final String printerName;
  final int pieces;
  final int printMinutes;
  final Decimal averagePower;
  final Decimal energyTariff;
  final Decimal printerPrice;
  final int printerLifespanHours;
  final Decimal maintenanceCostPerHour;
  final MaintenanceSource maintenanceSource;
  final int preparationMinutes;
  final int finishingMinutes;
  final int assemblyMinutes;
  final Decimal? laborCostPerHour;
  final Decimal failureRate;
  final Decimal packagingPerPiece;
  final Decimal extraCosts;
  final String channelId;
  final String channelName;
  final Decimal commission;
  final Decimal tax;
  final Decimal fixedFee;
  final FixedFeeBasis? fixedFeeBasis;
  final int? unitsPerOrder;
  final PriceMode priceMode;
  final Decimal? margin;
  final Decimal? markup;
  final List<AdjustedField> adjustedFields;
  final int rulesVersion;
  final List<SnapshotMaterial> materials;
  final Decimal totalWeight;
  final BatchCost cost;
  final PriceQuote quote;
}

final class SimulationSnapshot {
  const SimulationSnapshot({required this.details, required this.costing});

  final SimulationDetails details;
  final CostingSnapshot costing;
}

/// Uma simulação salva.
final class Simulation {
  const Simulation({required this.info, required this.snapshot});

  final RecordInfo info;
  final SimulationSnapshot snapshot;
}

/// Linha da lista.
final class SimulationSummary {
  const SimulationSummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.status,
    required this.unitCost,
    required this.suggestedPrice,
    required this.printerName,
    required this.channelName,
    required this.pieces,
    this.netMargin,
  });

  final String id;
  final String name;
  final String createdAt;
  final SimulationStatus status;
  final Decimal unitCost;
  final Decimal suggestedPrice;
  final String printerName;
  final String channelName;
  final int pieces;

  /// `null` quando a margem não se aplica.
  final Decimal? netMargin;
}

/// Os filtros da lista chegam na M009.
final class SimulationFilters implements ListFilters {
  const SimulationFilters();

  @override
  int get activeCount => 0;

  @override
  String get summary => '';

  @override
  bool operator ==(Object other) => other is SimulationFilters;

  @override
  int get hashCode => 0;
}
