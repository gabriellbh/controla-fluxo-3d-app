/// O que foi informado e usado, só com o que está salvo (RF-M008-17).
library;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../channels/domain/channel.dart';
import '../../../pricing/domain/batch_cost.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../printers/domain/printer_rules.dart';
import '../../../settings/domain/settings_rules.dart';
import '../../domain/simulation.dart';

const _bases = {
  FixedFeeBasis.perUnit: 'Por unidade',
  FixedFeeBasis.perOrder: 'Por pedido',
};

List<Widget> simulationData(BuildContext context, CostingSnapshot costing) {
  CfKeyValue pair(String label, String? value, [AdjustedField? field]) =>
      CfKeyValue(
        label: label,
        value: value,
        valueSemantics: value == null ? null : spokenText(value),
        badge: field != null && costing.adjustedFields.contains(field)
            ? const CfStatus(CfStatusKind.adjusted)
            : null,
      );
  String amount(CostComponent component) =>
      formatMoney(costing.cost.components[component]!.amount);
  final maintenance = formatCostPerHour(costing.maintenanceCostPerHour);
  final origin = costing.maintenanceSource == MaintenanceSource.printer
      ? 'da impressora'
      : 'geral';
  final units = costing.unitsPerOrder;
  final basis = costing.fixedFeeBasis;

  return [
    _section(context, 'Impressão', [
      pair('Impressora', costing.printerName),
      pair('Tempo de impressão', formatDuration(costing.printMinutes)),
      pair('Peças no lote', '${costing.pieces}'),
      pair('Peso total', formatWeight(costing.totalWeight)),
      for (final line in costing.materials)
        pair(
          [
            line.rollLabel == null
                ? line.materialName
                : 'Rolo ${line.rollLabel}',
            formatWeight(line.weight),
            formatCostPerKg(line.costPerKg),
          ].join(' · '),
          formatMoney(materialRowCost(line.weight, line.costPerKg)),
        ),
    ]),
    _section(context, 'Energia e máquina', [
      pair('Potência média', formatPower(costing.averagePower), .averagePower),
      pair('Consumo', formatEnergy(costing.cost.energyKwh)),
      pair('Tarifa', formatTariff(costing.energyTariff)),
      pair('Custo de energia', amount(CostComponent.energy)),
      pair('Valor da impressora', formatMoney(costing.printerPrice)),
      pair('Vida útil', formatHours(costing.printerLifespanHours)),
      pair(
        'Depreciação por hora',
        formatCostPerHour(
          depreciationPerHour(
            costing.printerPrice,
            costing.printerLifespanHours,
          ),
        ),
      ),
      pair('Depreciação da impressão', amount(CostComponent.depreciation)),
      pair('Manutenção por hora', '$maintenance ($origin)'),
      pair('Custo de manutenção', amount(CostComponent.maintenance)),
    ]),
    _section(context, 'Trabalho e extras', [
      pair('Preparação', formatDuration(costing.preparationMinutes)),
      pair('Acabamento', formatDuration(costing.finishingMinutes)),
      pair('Montagem', formatDuration(costing.assemblyMinutes)),
      pair('Valor da hora', formatCostPerHour(costing.laborCostPerHour)),
      pair(
        'Reserva para falhas',
        formatPercent(costing.failureRate),
        .failureRate,
      ),
      pair(
        'Embalagem por peça',
        formatMoney(costing.packagingPerPiece),
        .packaging,
      ),
      pair('Outros custos do lote', formatMoney(costing.extraCosts)),
    ]),
    _section(context, 'Canal e preço', [
      pair('Canal', costing.channelName),
      pair('Comissão', formatPercent(costing.commission), .commission),
      pair('Imposto', formatPercent(costing.tax), .tax),
      pair('Taxa fixa', formatMoney(costing.fixedFee), .fixedFee),
      if (basis != null)
        pair('Forma da taxa fixa', _bases[basis], .fixedFeeBasis),
      if (units != null) pair('Unidades por pedido', '$units'),
      if (costing.priceMode == PriceMode.margin)
        pair('Margem', formatPercent(costing.margin), .margin)
      else
        pair('Markup', formatPercent(costing.markup)),
    ]),
  ];
}

Widget textSection(BuildContext context, String title, String text) => _section(
  context,
  title,
  [Text(text, style: AppText.body.copyWith(color: context.colors.text))],
);

Widget _section(BuildContext context, String title, List<Widget> children) =>
    Padding(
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
