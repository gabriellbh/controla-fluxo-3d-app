/// As linhas da tela, com o resultado primeiro (RN-M009-05).
library;

import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/format/formats.dart';
import '../../domain/compare_simulations.dart';
import '../../domain/simulation.dart';

/// Uma célula já em texto. [highlight] é o destaque, se houver.
typedef ShownCell = ({String value, String? difference, String? highlight});

typedef ShownRow = ({String label, List<ShownCell> cells});

typedef _Format = String Function(Decimal value);

const _highlights = {
  Highlight.lowestCost: 'menor custo',
  Highlight.highestMargin: 'maior margem',
};

String _count(Decimal value) => value.value.split('.').first;

/// Com sinal e na unidade da linha; sem diferença, "igual".
String _difference(Decimal difference, _Format format) {
  final sign = compareDecimals(difference, Decimal('0'));
  if (sign == 0) return 'igual';
  return sign > 0
      ? '+${format(difference)}'
      : '−${format(subtractDecimals(Decimal('0'), difference))}';
}

List<ShownRow> comparisonRows(List<CostingSnapshot> items) {
  final rows = {
    for (final row in compareSimulations(items)) row.key: row.cells,
  };

  ShownRow line(
    String label,
    List<ComparisonCell> cells,
    _Format format, [
    _Format? difference,
  ]) => (
    label: label,
    cells: [
      for (final cell in cells)
        (
          value: cell.value == null ? '—' : format(cell.value!),
          difference: cell.difference == null
              ? null
              : _difference(cell.difference!, difference ?? format),
          highlight: _highlights[cell.highlight],
        ),
    ],
  );

  ShownRow money(String label, ComparisonKey key) =>
      line(label, rows[key]!, formatMoney);

  String duration(Decimal value) => formatDuration(int.parse(_count(value)));

  return [
    money('Custo por peça', .unitCost),
    money('Preço sugerido', .suggestedPrice),
    money('Preço mínimo', .minimumPrice),
    money('Lucro por peça', .unitProfit),
    line(
      'Margem',
      rows[ComparisonKey.netMargin]!,
      formatPercent,
      (value) => '${formatPercent(value).replaceAll('%', '')} p.p.',
    ),
    // Texto, sem diferença.
    (
      label: 'Material',
      cells: [
        for (final item in items)
          (
            value: [
              for (final material in item.materials)
                '${material.materialName}, ${formatWeight(material.weight)}',
            ].join('; '),
            difference: null,
            highlight: null,
          ),
      ],
    ),
    line('Tempo do lote', rows[ComparisonKey.printTime]!, duration),
    line('Peças', rows[ComparisonKey.pieces]!, _count),
    line(
      'Custo do lote',
      compareValues([for (final item in items) item.cost.total]),
      formatMoney,
    ),
    line('Peso do lote', rows[ComparisonKey.weight]!, formatWeight),
    money('Filamento por peça', .material),
    money('Energia por peça', .energy),
    money('Depreciação por peça', .depreciation),
    money('Manutenção por peça', .maintenance),
    money('Reserva para falhas por peça', .failureReserve),
    money('Mão de obra por peça', .labor),
    money('Embalagem por peça', .packaging),
    money('Outros por peça', .extras),
  ];
}
