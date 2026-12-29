/// Os blocos do detalhe, só com o que está salvo no produto.
library;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../channels/domain/channel.dart';
import '../../../pricing/domain/pricing.dart';
import '../../domain/product.dart';

const _bases = {
  FixedFeeBasis.perUnit: 'Por unidade',
  FixedFeeBasis.perOrder: 'Por pedido',
};

Widget productSection(
  BuildContext context,
  String title,
  List<Widget> children,
) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.xl),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: AppText.section.copyWith(color: context.colors.text),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      ...children,
    ],
  ),
);

Widget _pair(String label, String? value) => CfKeyValue(
  label: label,
  value: value,
  valueSemantics: value == null ? null : spokenText(value),
);

/// O que está por trás do custo, além das barras.
List<Widget> compositionValues(Product product) {
  final costing = product.costing!;
  return [
    _pair('Potência média', formatPower(costing.averagePower)),
    _pair('Tarifa', formatTariff(costing.energyTariff)),
    _pair('Valor da impressora', formatMoney(costing.printerPrice)),
    _pair('Embalagem por peça', formatMoney(costing.packagingPerPiece)),
    if (costing.priceMode == PriceMode.margin)
      _pair('Margem desejada', formatPercent(costing.margin))
    else
      _pair('Markup desejado', formatPercent(costing.markup)),
    _pair('Preço sugerido', formatMoney(product.suggestedPrice)),
  ];
}

List<Widget> technicalValues(TechnicalData technical) => [
  _pair('Impressora', technical.printerName),
  _pair('Peças no lote', '${technical.pieces}'),
  _pair('Tempo de impressão', formatDuration(technical.printMinutes)),
  for (final line in technical.materials)
    _pair(
      line.rollLabel == null ? line.materialName : 'Rolo ${line.rollLabel}',
      formatWeight(line.weight),
    ),
  _pair('Preparação', formatDuration(technical.preparationMinutes)),
  _pair('Acabamento', formatDuration(technical.finishingMinutes)),
  _pair('Montagem', formatDuration(technical.assemblyMinutes)),
  _pair('Reserva para falhas', formatPercent(technical.failureRate)),
  _pair('Outros custos do lote', formatMoney(technical.extraCosts)),
  if (technical.extraCostsDescription case final description?)
    _pair('Descrição dos outros custos', description),
];

List<Widget> feeValues(ProductFees fees) => [
  _pair('Canal', fees.channelName),
  _pair('Comissão', formatPercent(fees.commission)),
  _pair('Imposto', formatPercent(fees.tax)),
  _pair('Taxa fixa', formatMoney(fees.fixedFee)),
  if (fees.fixedFeeBasis case final basis?)
    _pair('Forma da taxa fixa', _bases[basis]),
  if (fees.unitsPerOrder case final units?)
    _pair('Unidades por pedido', '$units'),
];
