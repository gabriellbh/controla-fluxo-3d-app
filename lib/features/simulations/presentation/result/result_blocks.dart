/// Blocos do resultado, do formulário e do detalhe.
library;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../pricing/domain/batch_cost.dart';
import '../../../pricing/domain/pricing.dart';

/// Na ordem da tela, com os nomes do web.
const componentLabels = {
  CostComponent.material: 'Filamento',
  CostComponent.energy: 'Energia',
  CostComponent.depreciation: 'Depreciação',
  CostComponent.maintenance: 'Manutenção',
  CostComponent.labor: 'Mão de obra',
  CostComponent.packaging: 'Embalagem',
  CostComponent.failureReserve: 'Reserva para falhas',
  CostComponent.extras: 'Outros',
};

class ResultHeadline extends StatelessWidget {
  const ResultHeadline({required this.price, super.key});

  final Decimal price;

  @override
  Widget build(BuildContext context) => CfHeroValue(
    label: 'Preço sugerido',
    value: formatMoney(price),
    support: 'Já inclui comissão, imposto e taxa fixa do canal',
  );
}

/// Custo, mínimo e sugerido na mesma régua.
class ResultRuler extends StatelessWidget {
  const ResultRuler({
    required this.unitCost,
    required this.quote,
    this.tested,
    super.key,
  });

  final Decimal unitCost;
  final PriceQuote quote;

  /// Preço em teste.
  final Decimal? tested;

  @override
  Widget build(BuildContext context) {
    final price = quote.suggested.price;
    return CfPriceRuler(
      cost: formatMoney(unitCost),
      minimum: formatMoney(quote.minimum),
      price: formatMoney(price),
      priceLabel: 'Sugerido',
      costFraction: cfFraction(unitCost, price),
      minimumFraction: cfFraction(quote.minimum, price),
      testedFraction: tested == null ? null : cfFraction(tested, price),
    );
  }
}

/// "Dá para descontar até…", quando há folga sobre o mínimo.
class DiscountRoom extends StatelessWidget {
  const DiscountRoom({required this.quote, super.key});

  final PriceQuote quote;

  @override
  Widget build(BuildContext context) {
    final room = subtractDecimals(quote.suggested.price, quote.minimum);
    if (compareDecimals(room, Decimal('0')) <= 0) {
      return const SizedBox.shrink();
    }
    return Text(
      'Dá para descontar até ${formatMoney(room)} sem prejuízo',
      style: AppText.support.copyWith(color: context.colors.textSecondary),
    );
  }
}

class ResultAmounts extends StatelessWidget {
  const ResultAmounts({required this.quote, required this.pieces, super.key});

  final PriceQuote quote;
  final int pieces;

  @override
  Widget build(BuildContext context) {
    final sale = quote.suggested;
    final color = sale.isLoss ? context.colors.loss : context.colors.profit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CfKeyValue(label: 'Taxas do canal', value: formatMoney(sale.fees)),
        CfKeyValue(
          label: 'Lucro por peça',
          value: formatMoney(sale.profit),
          strong: true,
          valueColor: color,
        ),
        if (pieces > 1)
          CfKeyValue(
            label: 'Lucro do lote',
            value: formatMoney(perBatch(sale.profit, pieces)),
          ),
        CfKeyValue(
          label: 'Margem líquida',
          value: formatPercent(sale.netMargin),
        ),
      ],
    );
  }
}

/// Custo do lote em barras, e por grama e por hora.
class CostComposition extends StatelessWidget {
  const CostComposition({required this.cost, super.key});

  final BatchCost cost;

  @override
  Widget build(BuildContext context) {
    final perGram = formatCostPerGram(cost.costPerGram);
    final perHour = formatCostPerHour(cost.costPerHour);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        CfKeyValue(
          label: 'Custo do lote',
          value: formatMoney(cost.total),
          strong: true,
          showDivider: false,
        ),
        CfCostBars(
          items: [
            for (final MapEntry(key: component, value: label)
                in componentLabels.entries)
              CfCostBar(
                label: label,
                value: formatMoney(cost.components[component]!.amount),
                share: formatPercent(cost.components[component]!.share),
                fraction: cfFraction(
                  cost.components[component]!.amount,
                  cost.total,
                ),
              ),
          ],
        ),
        CfKeyValue(
          label: 'Custo por grama',
          value: perGram,
          valueSemantics: spokenText(perGram),
        ),
        CfKeyValue(
          label: 'Custo por hora',
          value: perHour,
          valueSemantics: spokenText(perHour),
          showDivider: false,
        ),
      ],
    );
  }
}
