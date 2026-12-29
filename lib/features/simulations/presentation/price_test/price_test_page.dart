import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/format/formats.dart';
import '../../../pricing/domain/price.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../pricing/domain/rules_version.dart';
import '../update_required.dart';

/// O que o teste usa: o custo, as taxas que valem e o resultado calculado.
typedef PriceTestData = ({
  String? name,
  String channelName,
  Decimal unitCost,
  PriceQuote quote,
  SaleFees fees,

  /// Versão das regras do custo mostrado.
  int rulesVersion,
});

/// Testar um preço (RF-M008-10). Nada do que se digita aqui é guardado.
Future<void> openPriceTest(BuildContext context, PriceTestData data) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        // Conferido no destino (DA18).
        builder: (context) => canRecalculate(data.rulesVersion)
            ? _PriceTestPage(data: data)
            : UpdateRequired(
                name: data.name ?? 'Testar um preço',
                purpose: 'testar um preço',
                onView: () => Navigator.of(context).pop(),
              ),
      ),
    );

class _PriceTestPage extends StatefulWidget {
  const _PriceTestPage({required this.data});

  final PriceTestData data;

  @override
  State<_PriceTestPage> createState() => _PriceTestPageState();
}

class _PriceTestPageState extends State<_PriceTestPage> {
  final _price = DecimalFieldController(decimals: 2);

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _use(Decimal value) => setState(() => _price.decimal = value);

  List<Widget> _result(BuildContext context, PriceEvaluation sale) {
    final data = widget.data;
    final minimum = data.quote.minimum;
    final suggested = data.quote.suggested.price;
    final color = sale.isLoss ? context.colors.loss : context.colors.profit;
    final difference = subtractDecimals(sale.price, suggested);
    String signed(Decimal value) => compareDecimals(value, Decimal('0')) < 0
        ? '−${formatMoney(subtractDecimals(Decimal('0'), value))}'
        : formatMoney(value);
    String minus(Decimal value) => compareDecimals(value, Decimal('0')) == 0
        ? formatMoney(value)
        : '−${formatMoney(value)}';

    return [
      if (sale.isLoss)
        CfNote(
          kind: CfNoteKind.error,
          title: 'Este preço dá prejuízo.',
          message:
              'Faltam ${formatMoney(subtractDecimals(minimum, sale.price))} '
              'para chegar ao mínimo de ${formatMoney(minimum)}.',
        ),
      CfPriceRuler(
        cost: formatMoney(data.unitCost),
        minimum: formatMoney(minimum),
        price: formatMoney(suggested),
        priceLabel: 'Sugerido',
        costFraction: cfFraction(data.unitCost, suggested),
        minimumFraction: cfFraction(minimum, suggested),
        testedFraction: cfFraction(sale.price, suggested),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CfKeyValue(label: 'Taxas do canal', value: minus(sale.fees)),
          CfKeyValue(label: 'Custo por peça', value: minus(data.unitCost)),
          CfKeyValue(
            label: sale.isLoss ? 'Prejuízo por peça' : 'Lucro por peça',
            value: signed(sale.profit),
            strong: true,
            valueColor: color,
          ),
          CfKeyValue(
            label: 'Margem líquida',
            value: formatPercent(sale.netMargin),
          ),
          CfKeyValue(
            label: 'Diferença para o sugerido',
            value: signed(difference),
            showDivider: false,
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final suggested = data.quote.suggested.price;
    final typed = _price.decimal;
    final result = typed == null
        ? null
        : switch (evaluatePrice(typed, data.unitCost, data.fees)) {
            PricingOk(:final value) => value,
            PricingFailed() => null,
          };
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: const Text('Testar um preço'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              Text(
                '${data.name ?? 'Esta peça'} · ${data.channelName}. O preço '
                'sugerido de ${formatMoney(suggested)} não muda.',
                style: AppText.support.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              DecimalField.money(
                label: 'Preço para testar',
                controller: _price,
                onChanged: (_) => setState(() {}),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  CfButton(
                    label: 'Usar o mínimo, ${formatMoney(data.quote.minimum)}',
                    variant: CfButtonVariant.secondary,
                    onPressed: () => _use(data.quote.minimum),
                  ),
                  CfButton(
                    label: 'Usar o sugerido, ${formatMoney(suggested)}',
                    variant: CfButtonVariant.secondary,
                    onPressed: () => _use(suggested),
                  ),
                ],
              ),
              if (result != null) ..._result(context, result),
            ],
          ),
        ),
      ),
    );
  }
}
