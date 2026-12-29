/// O que mudou nos cadastros desde que a simulação foi salva, e como aplicar
/// (RN-009-18 a 21). Porte de `parameterUpdate.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import '../../pricing/domain/pricing.dart';
import 'compare_channels.dart';
import 'saved_values.dart';
import 'simulate.dart';
import 'simulation.dart';

enum Parameter {
  material,
  printerPrice,
  lifespan,
  maintenance,
  power,
  tariff,
  labor,
  failureRate,
  packaging,
  commission,
  tax,
  fixedFee,
  fixedFeeBasis,
  margin,
}

/// [before] e [after] são [Decimal] ou [FixedFeeBasis]. [line] é a linha do
/// material, nula nos demais.
typedef ParameterChange = ({
  Parameter parameter,
  int? line,
  Object? before,
  Object? after,
});

/// Os escolhidos para os itens arquivados; no rolo, nulo é o custo padrão.
typedef Substitutes = ({
  String? printerId,
  String? channelId,
  Map<int, String?> rolls,
});

const Substitutes noSubstitutes = (printerId: null, channelId: null, rolls: {});

typedef Unavailable = ({bool printer, bool channel, List<int> lines});

final class UpdatePlan {
  const UpdatePlan({
    required this.unavailable,
    required this.changes,
    required this.kept,
    required this.before,
    required this.after,
    required this.draft,
    required this.saved,
  });

  final Unavailable unavailable;
  final List<ParameterChange> changes;

  /// Sem valor atual: o salvo continua.
  final List<Parameter> kept;
  final Calculation before;

  /// Nulo enquanto faltar algum substituto.
  final Calculation? after;

  /// O que o formulário passa a ter ao aplicar, com a camada que sobra.
  final SimulationDraft draft;
  final SavedValues saved;
}

Unavailable _unavailableIn(SimulationDraft draft, SimulationSources current) {
  bool missing(Iterable<String> ids, String? id) =>
      id != null && !ids.contains(id);
  final rolls = current.rolls.map((roll) => roll.id);
  return (
    printer: missing(current.printers.map((item) => item.id), draft.printerId),
    channel: missing(current.channels.map((item) => item.id), draft.channelId),
    lines: [
      for (final (index, line) in draft.materials.indexed)
        if (missing(rolls, line.rollId)) index,
    ],
  );
}

SimulationDraft _substitute(
  SimulationDraft draft,
  Unavailable unavailable,
  Substitutes substitutes,
) {
  final next = draft.withSelection(
    printerId: unavailable.printer ? substitutes.printerId : null,
    materials: [
      for (final (index, line) in draft.materials.indexed)
        if (unavailable.lines.contains(index) &&
            substitutes.rolls.containsKey(index))
          (
            savedLine: line.savedLine,
            materialTypeId: line.materialTypeId,
            rollId: substitutes.rolls[index],
            weight: line.weight,
          )
        else
          line,
    ],
  );
  // Trocar o canal assim descarta taxas e margem ajustadas (RN-009-10).
  final channelId = substitutes.channelId;
  return unavailable.channel && channelId != null
      ? withChannel(next, channelId)
      : next;
}

/// A camada depois da atualização: só o que não tem valor atual continua salvo.
({SimulationDraft draft, SavedValues saved, List<Parameter> kept}) _emptied(
  SimulationDraft draft,
  SimulationSources current,
  SavedValues saved,
  List<SavedLine?> currentLayer,
) {
  // O cálculo só com os cadastros diz o que existe hoje.
  final now = simulate(draft, current);
  final kept = <Parameter>{};

  /// Mantém o salvo do mesmo item quando não há valor atual.
  T? keep<T>(
    Parameter parameter,
    Object? nowValue,
    T? value, {
    bool same = true,
    bool report = true,
  }) {
    if (!same || nowValue != null || value == null) return null;
    if (report) kept.add(parameter);
    return value;
  }

  final printer = current.printers
      .where((item) => item.id == draft.printerId)
      .firstOrNull;
  final channel = current.channels
      .where((item) => item.id == draft.channelId)
      .firstOrNull;
  final samePrinter = draft.printerId == saved.printer.id;
  final sameChannel = draft.channelId == saved.channel.id;
  final hasPrinter = printer != null;
  final suggestions = now.suggestions;
  final batch = now.batch;

  final lines = <SavedLine>[];
  final materials = <MaterialDraft>[];
  for (final (index, line) in draft.materials.indexed) {
    final origin = currentLayer[index];
    final hasRoll =
        line.rollId == null ||
        current.rolls.any((roll) => roll.id == line.rollId);
    final keeps = origin != null && now.materials[index].costPerKg == null;
    if (keeps) {
      if (hasRoll) kept.add(Parameter.material);
      lines.add(origin);
    }
    materials.add((
      savedLine: keeps ? lines.length - 1 : null,
      materialTypeId: line.materialTypeId,
      rollId: line.rollId,
      weight: line.weight,
    ));
  }

  final printerPrice = keep(
    Parameter.printerPrice,
    printer?.purchasePrice,
    saved.printer.purchasePrice,
    same: samePrinter,
    report: hasPrinter,
  );
  final lifespanHours = keep(
    Parameter.lifespan,
    printer?.lifespanHours,
    saved.printer.lifespanHours,
    same: samePrinter,
    report: hasPrinter,
  );
  final ownMaintenance = keep(
    Parameter.maintenance,
    now.maintenance,
    saved.printer.ownMaintenance,
    same: samePrinter,
    report: hasPrinter,
  );
  final generalMaintenance = keep(
    Parameter.maintenance,
    now.maintenance,
    saved.generalMaintenance,
    report: hasPrinter,
  );
  final power = keep(
    Parameter.power,
    suggestions.averagePower,
    saved.printer.power,
    same: samePrinter,
    report: hasPrinter && draft.averagePower == null,
  );
  final tariff = keep(Parameter.tariff, batch.energyTariff, saved.tariff);
  final works = [
    batch.preparationMinutes,
    batch.finishingMinutes,
    batch.assemblyMinutes,
  ].any((minutes) => (minutes ?? 0) > 0);
  final laborCostPerHour = keep(
    Parameter.labor,
    batch.laborCostPerHour,
    saved.laborCostPerHour,
    report: works,
  );
  T? fromChannel<T>(
    Parameter parameter,
    Object? nowValue,
    T? value, {
    bool report = true,
  }) => keep(
    parameter,
    nowValue,
    value,
    same: sameChannel,
    report: channel != null && report,
  );
  final rates = saved.channel;

  final next = SavedValues(
    printer: (
      id: draft.printerId ?? '',
      // Sem o cadastro, o nome salvo é o que há.
      name: hasPrinter ? null : saved.printer.name,
      purchasePrice: printerPrice,
      lifespanHours: lifespanHours,
      ownMaintenance: ownMaintenance,
      power: power,
    ),
    typeIds: {for (final line in draft.materials) ?line.materialTypeId},
    lines: lines,
    channel: (
      id: draft.channelId ?? '',
      name: channel != null ? null : rates.name,
      // O que ficou passa a ser o original (RN-009-03).
      adjustments: (
        commission: draft.commission,
        tax: draft.tax,
        fixedFee: draft.fixedFee,
        fixedFeeBasis: draft.fixedFeeBasis,
        margin: draft.margin,
      ),
      packaging: fromChannel(
        Parameter.packaging,
        suggestions.packaging,
        rates.packaging,
        report: draft.packaging == null,
      ),
      commission: fromChannel(
        Parameter.commission,
        suggestions.commission,
        rates.commission,
      ),
      tax: fromChannel(Parameter.tax, suggestions.tax, rates.tax),
      fixedFee: fromChannel(
        Parameter.fixedFee,
        suggestions.fixedFee,
        rates.fixedFee,
      ),
      fixedFeeBasis: fromChannel(
        Parameter.fixedFeeBasis,
        suggestions.fixedFeeBasis,
        rates.fixedFeeBasis,
      ),
      margin: fromChannel(
        Parameter.margin,
        suggestions.margin,
        rates.margin,
        report: draft.priceMode == PriceMode.margin,
      ),
    ),
    tariff: tariff,
    laborCostPerHour: laborCostPerHour,
    failureRate: null,
    generalMaintenance: generalMaintenance,
  );

  return (
    draft: draft.withSelection(materials: materials),
    saved: next,
    kept: kept.toList(),
  );
}

bool _same(Object? a, Object? b) => a == null || b == null || a is FixedFeeBasis
    ? a == b
    : compareDecimals(a as Decimal, b as Decimal) == 0;

/// Só o que entra no cálculo; o ajustado é igual dos dois lados (RN-009-18).
List<ParameterChange> _changesBetween(Calculation before, Calculation after) {
  final changes = <ParameterChange>[];
  void compare(Parameter parameter, Object? a, Object? b, [int? line]) {
    if (!_same(a, b)) {
      changes.add((parameter: parameter, line: line, before: a, after: b));
    }
  }

  final a = before.batch;
  final sold = before.terms;
  final b = after.batch;
  final selling = after.terms;

  for (final (index, material) in a.materials.indexed) {
    compare(
      Parameter.material,
      material.costPerKg,
      b.materials[index].costPerKg,
      index,
    );
  }
  compare(Parameter.printerPrice, a.printerPrice, b.printerPrice);
  compare(Parameter.lifespan, a.printerLifespanHours, b.printerLifespanHours);
  compare(
    Parameter.maintenance,
    a.maintenanceCostPerHour,
    b.maintenanceCostPerHour,
  );
  compare(Parameter.power, a.averagePower, b.averagePower);
  compare(Parameter.tariff, a.energyTariff, b.energyTariff);
  if ([
    a.preparationMinutes,
    a.finishingMinutes,
    a.assemblyMinutes,
  ].any((minutes) => (minutes ?? 0) > 0)) {
    compare(Parameter.labor, a.laborCostPerHour, b.laborCostPerHour);
  }
  compare(Parameter.failureRate, a.failureRate, b.failureRate);
  compare(Parameter.packaging, a.packagingPerPiece, b.packagingPerPiece);
  compare(Parameter.commission, sold.commission, selling.commission);
  compare(Parameter.tax, sold.tax, selling.tax);
  compare(Parameter.fixedFee, sold.fixedFee, selling.fixedFee);
  // Sem taxa, a forma de cobrança não entra na conta.
  bool charges(Decimal? fee) =>
      fee != null && compareDecimals(fee, Decimal('0')) > 0;
  if (charges(sold.fixedFee) || charges(selling.fixedFee)) {
    compare(Parameter.fixedFeeBasis, sold.fixedFeeBasis, selling.fixedFeeBasis);
  }
  if (sold.priceMode == PriceMode.margin) {
    compare(Parameter.margin, sold.margin, selling.margin);
  }
  return changes;
}

/// O plano mostrado é o aplicado.
UpdatePlan planUpdate(
  SimulationDraft draft,
  SimulationSources current,
  SavedValues saved,
  Substitutes substitutes,
) {
  final effective = withSaved(draft, current, saved);
  final before = simulate(draft, effective);
  final unavailable = _unavailableIn(draft, current);
  final chosen = _substitute(draft, unavailable, substitutes);
  final layer = withSaved(chosen, current, saved).savedLines;
  final next = _emptied(chosen, current, saved, layer);
  final after = simulate(
    next.draft,
    withSaved(next.draft, current, next.saved),
  );
  final missing = _unavailableIn(chosen, current);

  return UpdatePlan(
    unavailable: unavailable,
    changes: _changesBetween(before, after),
    kept: next.kept,
    before: before,
    after: missing.printer || missing.channel || missing.lines.isNotEmpty
        ? null
        : after,
    draft: next.draft,
    saved: next.saved,
  );
}
