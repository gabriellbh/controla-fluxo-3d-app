/// Escolhe os valores que valem e entrega ao motor. Nenhuma conta é refeita
/// aqui (RN-M007-05). Porte de `simulate.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../materials/domain/roll_rules.dart';
import '../../pricing/domain/batch_cost.dart';
import '../../pricing/domain/price.dart';
import '../../pricing/domain/pricing.dart';
import '../../pricing/domain/rules_version.dart';
import '../../printers/domain/printer_rules.dart';
import '../../settings/domain/settings_rules.dart';
import 'simulation.dart';

T? _applied<T>(Adjustment<T>? adjustment, T? suggestion) =>
    adjustment != null ? adjustment.value : suggestion;

T? _pick<T>(
  Iterable<T> items,
  String? id,
  String Function(T item) idOf,
  SourceField field,
  List<SourceIssue> issues,
) {
  final found = items.where((item) => idOf(item) == id).firstOrNull;
  if (found == null) {
    issues.add(SourceIssue(field, unavailable: id != null));
  }
  return found;
}

(List<MaterialCalculation>, List<SourceIssue>) _readMaterials(
  SimulationDraft draft,
  SimulationSources sources,
) {
  final issues = <SourceIssue>[];
  final materials = <MaterialCalculation>[];
  for (final (index, line) in draft.materials.indexed) {
    final saved = index < sources.savedLines.length
        ? sources.savedLines[index]
        : null;
    // A linha salva não depende de cadastro: nome, rolo e custo vêm dela
    // (RN-009-02).
    if (saved != null && saved.costPerKg != null) {
      final weight = line.weight;
      final perKg = saved.costPerKg!;
      materials.add((
        type: (id: saved.materialTypeId, name: saved.materialName),
        roll: saved.rollId == null
            ? null
            : (id: saved.rollId!, label: saved.rollLabel ?? ''),
        costPerKg: perKg,
        costPerGram: divideDecimals(perKg, Decimal('1000'), scale: 40),
        cost: weight == null ? null : materialRowCost(weight, perKg),
      ));
      continue;
    }
    final type = _pick(
      sources.materialTypes,
      line.materialTypeId,
      (item) => item.id,
      MaterialTypeSource(index),
      issues,
    );
    // O rolo escolhido tem de ser do tipo; sem ele, não se cai no custo padrão
    // em silêncio.
    final roll = type != null && line.rollId != null
        ? _pick(
            sources.rolls.where((item) => item.materialTypeId == type.id),
            line.rollId,
            (item) => item.id,
            MaterialRollSource(index),
            issues,
          )
        : null;
    final costPerKg = type != null && line.rollId == null
        ? type.defaultCostPerKg
        // 40 casas, como as divisões do motor: o rolo inteiro custa o total
        // exato.
        : roll == null
        ? null
        : rollCostPerKg(roll.cost, scale: 40);
    final weight = line.weight;
    materials.add((
      type: type == null ? null : (id: type.id, name: type.name),
      roll: roll == null
          ? null
          : (
              id: roll.id,
              label: rollLabel(
                materialName: roll.materialName,
                brand: roll.brand,
                color: roll.color,
              ),
            ),
      costPerKg: costPerKg,
      costPerGram: costPerKg == null
          ? null
          : divideDecimals(costPerKg, Decimal('1000'), scale: 40),
      cost: costPerKg == null || weight == null
          ? null
          : materialRowCost(weight, costPerKg),
    ));
  }
  return (materials, issues);
}

Decimal? _totalOf(Iterable<Decimal?> weights) {
  var total = Decimal('0');
  for (final weight in weights) {
    if (weight == null) return null;
    total = addDecimals(total, weight);
  }
  return total;
}

Calculation simulate(SimulationDraft draft, SimulationSources sources) {
  final settings = sources.settings;
  final printerIssues = <SourceIssue>[];
  final channelIssues = <SourceIssue>[];
  final printer = _pick(
    sources.printers,
    draft.printerId,
    (item) => item.id,
    const PrinterSource(),
    printerIssues,
  );
  final channel = _pick(
    sources.channels,
    draft.channelId,
    (item) => item.id,
    const ChannelSource(),
    channelIssues,
  );
  final (materials, materialIssues) = _readMaterials(draft, sources);

  final Suggestions suggestions = (
    // Peso vazio conta como zero só para escolher a potência.
    averagePower: printer == null
        ? null
        : suggestPower(
            defaultPower: printer.defaultPower,
            materialPowers: printer.materialPowers,
            materials: [
              for (final (index, line) in draft.materials.indexed)
                if (materials[index].type != null)
                  (
                    materialTypeId: line.materialTypeId!,
                    weight: line.weight ?? Decimal('0'),
                  ),
            ],
          ),
    failureRate: settings.production.failureRate,
    packaging: channel?.packagingCost,
    commission: channel?.commission,
    tax: channel?.tax,
    fixedFee: channel?.fixedFee,
    fixedFeeBasis: channel?.fixedFeeBasis,
    margin: channel?.targetMargin,
  );
  final maintenance = printer == null
      ? null
      : resolveMaintenance(
          printer.maintenanceCostPerHour,
          settings.maintenance,
        );
  final lifespan = printer?.lifespanHours;

  final batch = BatchInput(
    pieces: draft.pieces,
    printMinutes: draft.printMinutes,
    materials: [
      for (final (index, line) in draft.materials.indexed)
        (weight: line.weight, costPerKg: materials[index].costPerKg),
    ],
    averagePower: _applied(draft.averagePower, suggestions.averagePower),
    energyTariff: settings.energy.tariff,
    printerPrice: printer?.purchasePrice,
    printerLifespanHours: lifespan == null ? null : Decimal('$lifespan'),
    maintenanceCostPerHour: maintenance?.costPerHour,
    preparationMinutes: draft.preparationMinutes,
    finishingMinutes: draft.finishingMinutes,
    assemblyMinutes: draft.assemblyMinutes,
    laborCostPerHour: settings.labor.costPerHour,
    failureRate: _applied(draft.failureRate, suggestions.failureRate),
    packagingPerPiece: _applied(draft.packaging, suggestions.packaging),
    extraCosts: draft.extraCosts,
  );
  final terms = SaleTerms(
    commission: _applied(draft.commission, suggestions.commission),
    tax: _applied(draft.tax, suggestions.tax),
    fixedFee: _applied(draft.fixedFee, suggestions.fixedFee),
    fixedFeeBasis: _applied(draft.fixedFeeBasis, suggestions.fixedFeeBasis),
    unitsPerOrder: draft.unitsPerOrder,
    priceMode: draft.priceMode,
    markup: draft.markup,
    margin: _applied(draft.margin, suggestions.margin),
  );

  // Uma pendência por causa: some do motor o que só falta porque o cadastro
  // falta.
  final causedBySource = <PricingField>{
    if (printer == null) ...[
      BatchField.printerPrice,
      BatchField.printerLifespanHours,
      BatchField.maintenanceCostPerHour,
      if (draft.averagePower == null) BatchField.averagePower,
    ],
    for (final (index, material) in materials.indexed)
      if (material.type == null ||
          (draft.materials[index].rollId != null && material.roll == null))
        MaterialCostPerKg(index),
    if (channel == null) ...[
      if (draft.packaging == null) BatchField.packagingPerPiece,
      if (draft.commission == null) TermsField.commission,
      if (draft.tax == null) TermsField.tax,
      if (draft.fixedFee == null) TermsField.fixedFee,
      if (draft.fixedFeeBasis == null) TermsField.fixedFeeBasis,
      if (draft.margin == null) TermsField.margin,
    ],
  };
  List<SimulationIssue> own(List<PricingIssue<PricingField>> issues) => [
    for (final (:field, :reason) in issues)
      if (!causedBySource.contains(field)) CalculationIssue(field, reason),
  ];

  final batchResult = calculateBatchCost(batch);
  // Sem canal, a embalagem não tem sugestão: aí o canal pende o custo, e não
  // só o preço.
  final channelBlocksCost = channel == null && draft.packaging == null;
  final costIssues = <SimulationIssue>[
    ...printerIssues,
    ...materialIssues,
    if (channelBlocksCost) ...channelIssues,
    if (batchResult case PricingFailed(:final issues)) ...own(issues),
  ];
  final cost = switch (batchResult) {
    PricingOk(:final value) when costIssues.isEmpty => value,
    _ => null,
  };

  // Sem custo, o preço é consultado só para listar o que falta nas condições de
  // venda.
  final priceResult = quotePrice(cost?.unitCost ?? Decimal('0'), terms);
  final priceIssues = <SimulationIssue>[
    if (!channelBlocksCost) ...channelIssues,
    if (priceResult case PricingFailed(:final issues)) ...own(issues),
    if (terms.fixedFeeBasis == .perOrder && draft.unitsPerOrder == null)
      const CalculationIssue(TermsField.unitsPerOrder, IssueReason.missing),
  ];
  final quote = switch (priceResult) {
    PricingOk(:final value) when cost != null && priceIssues.isEmpty => value,
    _ => null,
  };

  return Calculation(
    printer: printer,
    channel: channel,
    suggestions: suggestions,
    materials: materials,
    totalWeight: _totalOf(draft.materials.map((line) => line.weight)),
    maintenance: maintenance,
    batch: batch,
    terms: terms,
    cost: cost,
    quote: quote,
    costIssues: costIssues,
    priceIssues: priceIssues,
    rulesVersion: pricingRulesVersion,
  );
}
