import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../channels/domain/channel.dart';
import '../../domain/compare_channels.dart';

/// Comparar canais (RF-M008-11). Devolve o canal tocado.
Future<String?> openChannelComparison(
  BuildContext context, {
  required String? name,
  required ChannelComparisons comparisons,
}) => Navigator.of(context, rootNavigator: true).push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _ComparePage(name: name, comparisons: comparisons),
  ),
);

/// Como "14% + 6% + R$ 4,00", ou "Sem taxas".
String _fees(ChannelSummary channel) {
  bool some(Decimal? value) =>
      value != null && compareDecimals(value, Decimal('0')) > 0;
  final parts = [
    if (some(channel.commission)) formatPercent(channel.commission),
    if (some(channel.tax)) formatPercent(channel.tax),
    if (some(channel.fixedFee)) formatMoney(channel.fixedFee),
  ];
  return parts.isEmpty ? 'Sem taxas' : parts.join(' + ');
}

class _ComparePage extends StatelessWidget {
  const _ComparePage({required this.name, required this.comparisons});

  final String? name;
  final ChannelComparisons comparisons;

  Widget _row(BuildContext context, ChannelComparison row) {
    final c = context.colors;
    final sale = row.quote.suggested;
    Widget amount(String label, Decimal value, {Color? color}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.support.copyWith(color: c.textSecondary)),
        Text(
          formatMoney(value),
          style: AppText.bodyStrong.copyWith(color: color ?? c.text),
        ),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: row.isSelected,
        child: Material(
          color: row.isSelected ? c.highlightSoft : c.background,
          shape: Border(bottom: BorderSide(color: c.border)),
          child: InkWell(
            onTap: () => Navigator.of(context).pop(row.channel.id),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.channel.name,
                              style: AppText.bodyStrong.copyWith(color: c.text),
                            ),
                            Text(
                              _fees(row.channel),
                              style: AppText.support.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (row.isSelected)
                        const CfStatus(CfStatusKind.ready, label: 'Escolhido')
                      else
                        Icon(AppIcons.chevronRight, color: c.textSecondary),
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.xl,
                    runSpacing: AppSpacing.sm,
                    children: [
                      amount('Mínimo', row.quote.minimum),
                      amount('Sugerido', sale.price),
                      amount(
                        sale.isLoss ? 'Prejuízo' : 'Lucro',
                        sale.profit,
                        color: sale.isLoss ? c.loss : c.profit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    Widget note(String text) => Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Text(text, style: secondary),
    );
    final selected = comparisons.rows.where((row) => row.isSelected);
    final unitCost = selected.firstOrNull?.unitCost;
    final out = comparisons.unconfigured;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: const Text('Comparar canais'),
      ),
      body: SafeArea(
        child: ListView(
          children: [
            note(
              '${name ?? 'Esta peça'}'
              '${unitCost == null ? '' : ', custo de ${formatMoney(unitCost)}'}'
              '. Toque em um canal para usá-lo.',
            ),
            for (final row in comparisons.rows) _row(context, row),
            if (out > 0)
              note(
                out == 1
                    ? '1 canal não configurado ficou de fora.'
                    : '$out canais não configurados ficaram de fora.',
              ),
            note(
              'Trocar o canal troca também as taxas e a margem. Ajustes '
              'feitos à mão são descartados, e dá para desfazer.',
            ),
          ],
        ),
      ),
    );
  }
}
