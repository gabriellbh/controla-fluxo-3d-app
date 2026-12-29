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

/// O que a simulação salvou de uma linha; `costPerKg` nulo usa o cadastro.
typedef SavedLine = ({
  String materialTypeId,
  String materialName,
  String? rollId,
  String? rollLabel,
  Decimal? costPerKg,
});

/// [savedLine] é a posição da linha no registro que se edita ou copia.
typedef MaterialDraft = ({
  int? savedLine,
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

  SimulationDraft withSelection({
    String? printerId,
    List<MaterialDraft>? materials,
  }) => SimulationDraft(
    printerId: printerId ?? this.printerId,
    pieces: pieces,
    printMinutes: printMinutes,
    materials: materials ?? this.materials,
    averagePower: averagePower,
    preparationMinutes: preparationMinutes,
    finishingMinutes: finishingMinutes,
    assemblyMinutes: assemblyMinutes,
    failureRate: failureRate,
    packaging: packaging,
    extraCosts: extraCosts,
    channelId: channelId,
    commission: commission,
    tax: tax,
    fixedFee: fixedFee,
    fixedFeeBasis: fixedFeeBasis,
    unitsPerOrder: unitsPerOrder,
    priceMode: priceMode,
    margin: margin,
    markup: markup,
  );

  SimulationDraft withMargin(Adjustment<Decimal>? margin) => SimulationDraft(
    printerId: printerId,
    pieces: pieces,
    printMinutes: printMinutes,
    materials: materials,
    averagePower: averagePower,
    preparationMinutes: preparationMinutes,
    finishingMinutes: finishingMinutes,
    assemblyMinutes: assemblyMinutes,
    failureRate: failureRate,
    packaging: packaging,
    extraCosts: extraCosts,
    channelId: channelId,
    commission: commission,
    tax: tax,
    fixedFee: fixedFee,
    fixedFeeBasis: fixedFeeBasis,
    unitsPerOrder: unitsPerOrder,
    priceMode: priceMode,
    margin: margin,
    markup: markup,
  );

  /// O campo tem valor próprio, e não o sugerido.
  bool adjusts(AdjustedField field) =>
      switch (field) {
        .averagePower => averagePower,
        .packaging => packaging,
        .failureRate => failureRate,
        .commission => commission,
        .tax => tax,
        .fixedFee => fixedFee,
        .fixedFeeBasis => fixedFeeBasis,
        .margin => margin,
      } !=
      null;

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
    this.savedLines = const [],
  });

  /// Por linha do rascunho: os valores salvos que valem para ela.
  final List<SavedLine?> savedLines;

  final List<PrinterOption> printers;
  final List<MaterialTypeSummary> materialTypes;
  final List<RollOption> rolls;
  final List<ChannelSummary> channels;
  final Settings settings;
}

/// O rolo salvo que não está mais disponível, oferecido só à linha que o
/// salvou.
typedef LineRoll = ({String id, String materialTypeId, String label});

/// Os cadastros atuais com os valores salvos por cima.
final class EffectiveSources extends SimulationSources {
  const EffectiveSources({
    required super.printers,
    required super.materialTypes,
    required super.rolls,
    required super.channels,
    required super.settings,
    required super.savedLines,
    required this.lineRolls,
    required this.archived,
    required this.powerToCheck,
  });

  final List<LineRoll?> lineRolls;

  /// O item escolhido é o salvo e não está mais disponível.
  final ({bool printer, bool channel, List<bool> lines}) archived;

  /// Tipos trocados sem sugestão atual de potência (RN-009-09).
  final bool powerToCheck;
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
    this.kept,
  });

  /// O resultado e a versão das regras do registro, sem recálculo (RN-009-04).
  Calculation keeping(CostingSnapshot original) => Calculation(
    printer: printer,
    channel: channel,
    suggestions: suggestions,
    materials: materials,
    totalWeight: totalWeight,
    maintenance: maintenance,
    batch: batch,
    terms: terms,
    cost: original.cost,
    quote: original.quote,
    costIssues: const [],
    priceIssues: const [],
    rulesVersion: original.rulesVersion,
    kept: original,
  );

  /// O registro cujo resultado foi mantido.
  final CostingSnapshot? kept;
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

  /// O mesmo retrato com outro resultado.
  CostingSnapshot withResult({
    required BatchCost cost,
    required PriceQuote quote,
  }) => CostingSnapshot(
    printerId: printerId,
    printerName: printerName,
    pieces: pieces,
    printMinutes: printMinutes,
    averagePower: averagePower,
    energyTariff: energyTariff,
    printerPrice: printerPrice,
    printerLifespanHours: printerLifespanHours,
    maintenanceCostPerHour: maintenanceCostPerHour,
    maintenanceSource: maintenanceSource,
    preparationMinutes: preparationMinutes,
    finishingMinutes: finishingMinutes,
    assemblyMinutes: assemblyMinutes,
    laborCostPerHour: laborCostPerHour,
    failureRate: failureRate,
    packagingPerPiece: packagingPerPiece,
    extraCosts: extraCosts,
    channelId: channelId,
    channelName: channelName,
    commission: commission,
    tax: tax,
    fixedFee: fixedFee,
    fixedFeeBasis: fixedFeeBasis,
    unitsPerOrder: unitsPerOrder,
    priceMode: priceMode,
    margin: margin,
    markup: markup,
    adjustedFields: adjustedFields,
    rulesVersion: rulesVersion,
    materials: materials,
    totalWeight: totalWeight,
    cost: cost,
    quote: quote,
  );

  /// O mesmo retrato com as unidades e as marcas informadas.
  CostingSnapshot withSaleInfo({
    required int? unitsPerOrder,
    required List<AdjustedField> adjustedFields,
  }) => CostingSnapshot(
    printerId: printerId,
    printerName: printerName,
    pieces: pieces,
    printMinutes: printMinutes,
    averagePower: averagePower,
    energyTariff: energyTariff,
    printerPrice: printerPrice,
    printerLifespanHours: printerLifespanHours,
    maintenanceCostPerHour: maintenanceCostPerHour,
    maintenanceSource: maintenanceSource,
    preparationMinutes: preparationMinutes,
    finishingMinutes: finishingMinutes,
    assemblyMinutes: assemblyMinutes,
    laborCostPerHour: laborCostPerHour,
    failureRate: failureRate,
    packagingPerPiece: packagingPerPiece,
    extraCosts: extraCosts,
    channelId: channelId,
    channelName: channelName,
    commission: commission,
    tax: tax,
    fixedFee: fixedFee,
    fixedFeeBasis: fixedFeeBasis,
    unitsPerOrder: unitsPerOrder,
    priceMode: priceMode,
    margin: margin,
    markup: markup,
    adjustedFields: adjustedFields,
    rulesVersion: rulesVersion,
    materials: materials,
    totalWeight: totalWeight,
    cost: cost,
    quote: quote,
  );

  /// O mesmo retrato com os nomes e as marcas de agora.
  CostingSnapshot renamed({
    required String printerName,
    required String channelName,
    required List<SnapshotMaterial> materials,
    required List<AdjustedField> adjustedFields,
  }) => CostingSnapshot(
    printerId: printerId,
    printerName: printerName,
    pieces: pieces,
    printMinutes: printMinutes,
    averagePower: averagePower,
    energyTariff: energyTariff,
    printerPrice: printerPrice,
    printerLifespanHours: printerLifespanHours,
    maintenanceCostPerHour: maintenanceCostPerHour,
    maintenanceSource: maintenanceSource,
    preparationMinutes: preparationMinutes,
    finishingMinutes: finishingMinutes,
    assemblyMinutes: assemblyMinutes,
    laborCostPerHour: laborCostPerHour,
    failureRate: failureRate,
    packagingPerPiece: packagingPerPiece,
    extraCosts: extraCosts,
    channelId: channelId,
    channelName: channelName,
    commission: commission,
    tax: tax,
    fixedFee: fixedFee,
    fixedFeeBasis: fixedFeeBasis,
    unitsPerOrder: unitsPerOrder,
    priceMode: priceMode,
    margin: margin,
    markup: markup,
    adjustedFields: adjustedFields,
    rulesVersion: rulesVersion,
    materials: materials,
    totalWeight: totalWeight,
    cost: cost,
    quote: quote,
  );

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

enum SimulationSort { newest, name, costAsc, priceDesc, marginDesc }

/// Um item escolhido como filtro; o nome vai no resumo.
typedef FilterChoice = ({String id, String name});

/// Uma opção por grupo, combinadas (RF-M009-02). [from] e [to] são dias, como
/// `2026-12-24`, em São Paulo.
final class SimulationFilters implements ListFilters {
  const SimulationFilters({
    this.status,
    this.channel,
    this.printer,
    this.materialType,
    this.from,
    this.to,
    this.sort = SimulationSort.newest,
  });

  final SimulationStatus? status;
  final FilterChoice? channel;
  final FilterChoice? printer;
  final FilterChoice? materialType;
  final String? from;
  final String? to;
  final SimulationSort sort;

  /// A data inicial depois da final não é consultada.
  bool get periodInverted =>
      from != null && to != null && from!.compareTo(to!) > 0;

  /// A ordem não conta; o período conta uma vez.
  @override
  int get activeCount => [
    status != null,
    channel != null,
    printer != null,
    materialType != null,
    from != null || to != null,
  ].where((active) => active).length;

  @override
  String get summary {
    String day(String value) => value.split('-').reversed.join('/');
    return [
      if (status == SimulationStatus.approved) 'aprovadas',
      if (status == SimulationStatus.underReview) 'em análise',
      if (channel != null) 'canal ${channel!.name}',
      if (printer != null) 'impressora ${printer!.name}',
      if (materialType != null) 'material ${materialType!.name}',
      if (from != null && to != null)
        'de ${day(from!)} a ${day(to!)}'
      else if (from != null)
        'desde ${day(from!)}'
      else if (to != null)
        'até ${day(to!)}',
    ].join(', ');
  }

  @override
  bool operator ==(Object other) =>
      other is SimulationFilters &&
      other.status == status &&
      other.channel == channel &&
      other.printer == printer &&
      other.materialType == materialType &&
      other.from == from &&
      other.to == to &&
      other.sort == sort;

  @override
  int get hashCode =>
      Object.hash(status, channel, printer, materialType, from, to, sort);
}
