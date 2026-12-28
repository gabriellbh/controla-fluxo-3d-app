import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';
import 'cf_list_row.dart';

@immutable
class CfCostBar {
  const CfCostBar({
    required this.label,
    required this.value,
    required this.share,
    required this.fraction,
  });

  final String label;
  final String value;

  /// Participação formatada. A soma exibida não é ajustada para 100%.
  final String share;

  /// Comprimento da barra, de 0 a 1.
  final double fraction;
}

/// Composição do custo em barras horizontais, com rótulo e valor.
class CfCostBars extends StatelessWidget {
  const CfCostBars({required this.items, super.key});

  final List<CfCostBar> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const radius = BorderRadius.all(Radius.circular(3));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        for (final item in items)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 5,
              children: [
                CfPairWrap(
                  start: Text(
                    item.label,
                    style: AppText.body.copyWith(color: c.text),
                  ),
                  end: Text.rich(
                    TextSpan(
                      text: item.value,
                      style: AppText.bodyStrong.copyWith(color: c.text),
                      children: [
                        TextSpan(
                          text: '  ${item.share}',
                          style: AppText.support.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  height: 6,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: radius,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: item.fraction.clamp(0, 1).toDouble(),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.highlight,
                        borderRadius: radius,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
