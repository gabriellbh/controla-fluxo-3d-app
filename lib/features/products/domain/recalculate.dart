/// Produto → camada salva → plano da atualização de parâmetros → antes e depois
/// (RN-010-10 a 16). Porte de `recalculate.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import '../../pricing/domain/pricing.dart';
import '../../simulations/domain/parameter_update.dart';
import '../../simulations/domain/saved_values.dart';
import '../../simulations/domain/simulate.dart';
import '../../simulations/domain/simulation.dart';
import '../../simulations/domain/snapshot.dart';
import 'estimate.dart';
import 'product.dart';
import 'product_from.dart';

typedef CostBefore = ({
  Decimal unitCost,
  Decimal? suggestedPrice,
  Decimal? netMargin,
});

typedef CostAfter = ({
  Decimal unitCost,
  Decimal suggestedPrice,
  Decimal? netMargin,
  Decimal? netMarginAtSuggested,
});

/// O rascunho e a conta com o que falta, para a tela explicar (RN-010-14).
typedef PendingCalculation = ({SimulationDraft draft, Calculation calculation});

final class RecalculationPlan {
  const RecalculationPlan({
    required this.unavailable,
    required this.changes,
    required this.kept,
    required this.before,
    required this.after,
    required this.issues,
    required this.pending,
    required this.costing,
  });

  final Unavailable unavailable;
  final List<ParameterChange> changes;

  /// Sem valor atual: o salvo continua.
  final List<Parameter> kept;
  final CostBefore before;

  /// Nulo se faltar substituto ou valor.
  final CostAfter? after;
  final List<SimulationIssue> issues;
  final PendingCalculation? pending;
  final CostingSnapshot? costing;
}

bool _same(Object? a, Object? b) =>
    a == null || b == null || a is FixedFeeBasis || b is FixedFeeBasis
    ? a == b
    : compareDecimals(a as Decimal, b as Decimal) == 0;

/// As marcas de ajuste que ainda valem. Canal escolhido depois do cálculo traz
/// as taxas atuais dele: o ajustado no anterior deixa de valer (RN-010-07, 12).
List<AdjustedField> _validMarks(Product product) {
  final costing = product.costing;
  if (costing == null) return const [];
  final fees = product.fees;
  final switched = fees.channelId != costing.channelId;
  bool holds(Object? current, Object? saved) =>
      !switched && _same(current, saved);
  return [
    for (final mark in costing.adjustedFields)
      if (switch (mark) {
        .commission => holds(fees.commission, costing.commission),
        .tax => holds(fees.tax, costing.tax),
        .fixedFee => holds(fees.fixedFee, costing.fixedFee),
        .fixedFeeBasis => holds(fees.fixedFeeBasis, costing.fixedFeeBasis),
        _ => true,
      })
        mark,
  ];
}

SimulationDraft _draftOf(
  Product product,
  TechnicalData technical,
  List<AdjustedField> marks,
) {
  final costing = product.costing;
  final fees = product.fees;
  Adjustment<T>? adjusted<T>(AdjustedField field, T? value) =>
      marks.contains(field) ? Adjustment(value) : null;

  return SimulationDraft(
    printerId: technical.printerId,
    pieces: technical.pieces,
    printMinutes: technical.printMinutes,
    materials: [
      for (final (index, line) in technical.materials.indexed)
        (
          savedLine: index,
          materialTypeId: line.materialTypeId,
          rollId: line.rollId,
          weight: line.weight,
        ),
    ],
    averagePower: adjusted(.averagePower, costing?.averagePower),
    preparationMinutes: technical.preparationMinutes,
    finishingMinutes: technical.finishingMinutes,
    assemblyMinutes: technical.assemblyMinutes,
    // Reserva e margem entram sempre como ajuste, para não serem trocadas
    // pelas atuais.
    failureRate: Adjustment(technical.failureRate),
    packaging: adjusted(.packaging, costing?.packagingPerPiece),
    extraCosts: technical.extraCosts,
    channelId: fees.channelId,
    commission: adjusted(.commission, costing?.commission),
    tax: adjusted(.tax, costing?.tax),
    fixedFee: adjusted(.fixedFee, costing?.fixedFee),
    fixedFeeBasis: adjusted(.fixedFeeBasis, costing?.fixedFeeBasis),
    unitsPerOrder: fees.unitsPerOrder ?? 1,
    priceMode: costing?.priceMode ?? .margin,
    margin: costing != null && costing.priceMode == .margin
        ? Adjustment(costing.margin)
        : null,
    markup: costing?.markup,
  );
}

/// Sem composição não há o que manter: só identificadores e nomes.
SavedValues _namesOnly(ProductFees fees, TechnicalData technical) =>
    SavedValues(
      printer: (
        id: technical.printerId,
        name: technical.printerName,
        purchasePrice: null,
        lifespanHours: null,
        ownMaintenance: null,
        power: null,
      ),
      typeIds: {for (final line in technical.materials) line.materialTypeId},
      lines: [
        for (final line in technical.materials)
          (
            materialTypeId: line.materialTypeId,
            materialName: line.materialName,
            rollId: line.rollId,
            rollLabel: line.rollLabel,
            costPerKg: null,
          ),
      ],
      channel: (
        id: fees.channelId,
        name: fees.channelName,
        adjustments: (
          commission: null,
          tax: null,
          fixedFee: null,
          fixedFeeBasis: null,
          margin: null,
        ),
        packaging: null,
        commission: null,
        tax: null,
        fixedFee: null,
        fixedFeeBasis: null,
        margin: null,
      ),
      tariff: null,
      laborCostPerHour: null,
      failureRate: null,
      generalMaintenance: null,
    );

const _fromChannel = {
  Parameter.packaging,
  Parameter.commission,
  Parameter.tax,
  Parameter.fixedFee,
  Parameter.fixedFeeBasis,
  Parameter.margin,
};

/// Taxas e embalagem comparadas com o que o produto tem salvo, mesmo com o
/// canal trocado.
List<ParameterChange> _channelChanges(Product product, CostingSnapshot next) {
  final fees = product.fees;
  final costing = product.costing;
  final zero = Decimal('0');
  final rows = <(Parameter, Object?, Object?)>[
    (.commission, fees.commission, next.commission),
    (.tax, fees.tax, next.tax),
    (.fixedFee, fees.fixedFee, next.fixedFee),
    if (!_same(fees.fixedFee, zero) || !_same(next.fixedFee, zero))
      (.fixedFeeBasis, fees.fixedFeeBasis, next.fixedFeeBasis),
    if (costing != null)
      (.packaging, costing.packagingPerPiece, next.packagingPerPiece),
  ];
  return [
    for (final (parameter, before, after) in rows)
      if (!_same(before, after))
        (parameter: parameter, line: null, before: before, after: after),
  ];
}

Decimal? _marginOf(Decimal price, Decimal unitCost, ProductFees fees) =>
    switch (estimate(price, unitCost, fees)) {
      PricingOk(:final value) => value.netMargin,
      PricingFailed() => null,
    };

/// Só para produto com dados técnicos.
RecalculationPlan planRecalculation(
  Product product,
  SimulationSources current,
  Substitutes substitutes,
) {
  final technical = product.technical!;
  final composition = product.costing;
  final marks = _validMarks(product);
  final original = _draftOf(product, technical, marks);
  final saved = composition == null
      ? _namesOnly(product.fees, technical)
      : savedValuesOf(composition);
  final plan = planUpdate(original, current, saved, substitutes);

  // Trocar o canal arquivado descarta a margem na simulação; no produto ela é
  // mantida (RN-010-12).
  final draft = plan.draft.withMargin(original.margin);
  final calculation = plan.after == null
      ? null
      : simulate(draft, withSaved(draft, current, plan.saved));
  final snapshot = calculation == null ? null : toCosting(draft, calculation);
  final costing = snapshot?.withSaleInfo(
    // A consideração de 1 unidade é só da conta: o que não foi informado
    // continua vazio.
    unitsPerOrder: snapshot.fixedFeeBasis == .perOrder
        ? product.fees.unitsPerOrder
        : null,
    adjustedFields: [
      for (final mark in marks)
        if (draft.adjusts(mark)) mark,
    ],
  );
  final suggested = costing?.quote.suggested.price;

  return RecalculationPlan(
    unavailable: plan.unavailable,
    changes: costing == null
        ? const []
        : [
            for (final change in plan.changes)
              if (!_fromChannel.contains(change.parameter)) change,
            ..._channelChanges(product, costing),
          ],
    kept: composition == null ? const [] : plan.kept,
    before: (
      unitCost: product.unitCost,
      suggestedPrice: product.suggestedPrice,
      netMargin: _marginOf(product.salePrice, product.unitCost, product.fees),
    ),
    after: costing == null
        ? null
        : (
            unitCost: costing.cost.unitCost,
            suggestedPrice: suggested!,
            netMargin: _marginOf(
              product.salePrice,
              costing.cost.unitCost,
              feesFromCosting(costing),
            ),
            netMarginAtSuggested: _marginOf(
              suggested,
              costing.cost.unitCost,
              feesFromCosting(costing),
            ),
          ),
    issues: calculation == null
        ? const []
        : [...calculation.costIssues, ...calculation.priceIssues],
    pending: calculation != null && snapshot == null
        ? (draft: draft, calculation: calculation)
        : null,
    costing: costing,
  );
}
