import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/decimal.dart';
import 'cf_list_row.dart';

/// Quanto de 100% já foi usado: rótulo, valor e barra.
class CfPercentBar extends StatelessWidget {
  const CfPercentBar({
    required this.label,
    required this.value,
    required this.percent,
    this.valueSemantics,
    this.help,
    super.key,
  });

  final String label;

  /// Texto pronto, como `50,00%`.
  final String value;

  /// Só para o comprimento da barra; `null` a deixa vazia.
  final Decimal? percent;
  final String? valueSemantics;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = BorderRadius.all(Radius.circular(3));
    final secondary = AppText.body.copyWith(color: c.textSecondary);
    final fraction = percent == null
        ? 0.0
        : (double.parse(percent!.value) / 100).clamp(0.0, 1.0);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          CfPairWrap(
            start: Text(label, style: secondary),
            end: Text(
              value,
              semanticsLabel: valueSemantics,
              style: AppText.bodyStrong.copyWith(color: c.text),
            ),
          ),
          Container(
            height: 6,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: c.border, borderRadius: radius),
            child: FractionallySizedBox(
              widthFactor: fraction,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.highlight,
                  borderRadius: radius,
                ),
              ),
            ),
          ),
          if (help != null)
            Text(
              help!,
              style: AppText.support.copyWith(color: c.textSecondary),
            ),
        ],
      ),
    );
  }
}
