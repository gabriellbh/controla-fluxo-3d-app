/// Linhas, diferenças para a primeira e destaques, só com valores salvos
/// (RN-009-26 e 27). Porte de `compareSimulations.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../pricing/domain/batch_cost.dart';
import '../../pricing/domain/pricing.dart';
import 'simulation.dart';

enum ComparisonKey {
  pieces,
  weight,
  printTime,
  material,
  energy,
  depreciation,
  maintenance,
  failureReserve,
  labor,
  packaging,
  extras,
  unitCost,
  minimumPrice,
  suggestedPrice,
  unitProfit,
  netMargin,
}

enum Highlight { lowestCost, highestMargin }

/// [difference] é para a primeira selecionada; nula nela e quando um dos dois
/// não se aplica.
typedef ComparisonCell = ({
  Decimal? value,
  Decimal? difference,
  Highlight? highlight,
});

typedef ComparisonRow = ({ComparisonKey key, List<ComparisonCell> cells});

Decimal? _read(ComparisonKey key, CostingSnapshot item) {
  Decimal component(CostComponent component) =>
      perPiece(item.cost.components[component]!.amount, item.pieces);
  return switch (key) {
    .pieces => Decimal('${item.pieces}'),
    .weight => item.totalWeight,
    .printTime => Decimal('${item.printMinutes}'),
    .material => component(CostComponent.material),
    .energy => component(CostComponent.energy),
    .depreciation => component(CostComponent.depreciation),
    .maintenance => component(CostComponent.maintenance),
    .failureReserve => component(CostComponent.failureReserve),
    .labor => component(CostComponent.labor),
    .packaging => component(CostComponent.packaging),
    .extras => component(CostComponent.extras),
    .unitCost => item.cost.unitCost,
    .minimumPrice => item.quote.minimum,
    .suggestedPrice => item.quote.suggested.price,
    .unitProfit => item.quote.suggested.profit,
    .netMargin => item.quote.suggested.netMargin,
  };
}

/// O valor que é melhor que os outros; nulo se todos forem iguais. [better] é
/// o sinal da comparação que ganha.
Decimal? _bestOf(List<Decimal?> values, int better) {
  final present = values.nonNulls.cast<Decimal>().toList();
  if (present.isEmpty) return null;
  var best = present.first;
  for (final value in present) {
    if (compareDecimals(value, best).sign == better) best = value;
  }
  return present.any((value) => compareDecimals(value, best) != 0)
      ? best
      : null;
}

/// As linhas de uma comparação, a partir do valor de cada item.
List<ComparisonCell> compareValues(
  List<Decimal?> values, {
  Highlight? highlight,
}) {
  // Diferença e destaque partem do que aparece: duas casas.
  final shown = [
    for (final value in values) value == null ? null : roundDecimal(value, 2),
  ];
  final best = switch (highlight) {
    Highlight.lowestCost => _bestOf(shown, -1),
    Highlight.highestMargin => _bestOf(shown, 1),
    null => null,
  };
  final reference = shown.firstOrNull;
  return [
    for (final (index, value) in values.indexed)
      (
        value: value,
        difference: index > 0 && shown[index] != null && reference != null
            ? subtractDecimals(shown[index]!, reference)
            : null,
        highlight:
            best != null &&
                shown[index] != null &&
                compareDecimals(shown[index]!, best) == 0
            ? highlight
            : null,
      ),
  ];
}

List<ComparisonRow> compareSimulations(List<CostingSnapshot> items) => [
  for (final key in ComparisonKey.values)
    (
      key: key,
      cells: compareValues(
        [for (final item in items) _read(key, item)],
        highlight: switch (key) {
          ComparisonKey.unitCost => Highlight.lowestCost,
          ComparisonKey.netMargin => Highlight.highestMargin,
          _ => null,
        },
      ),
    ),
];
