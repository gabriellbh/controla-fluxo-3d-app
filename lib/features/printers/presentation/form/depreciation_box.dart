import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';

/// Depreciação por hora, calculada enquanto se digita.
class DepreciationBox extends StatelessWidget {
  const DepreciationBox({required this.value, super.key});

  final Decimal? value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    final formatted = formatCostPerHour(value);
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadius.medium,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Depreciação por hora', style: secondary),
              Text(
                formatted,
                semanticsLabel: spokenText(formatted),
                style: AppText.title.copyWith(color: c.text),
              ),
              Text(
                value == null
                    ? 'Informe o valor de aquisição e a vida útil.'
                    : 'Valor de aquisição ÷ vida útil',
                style: secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
