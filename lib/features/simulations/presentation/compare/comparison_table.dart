import 'package:flutter/material.dart' hide Simulation;

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../domain/simulation.dart';
import 'comparison_rows.dart';

/// Uma coluna por simulação; a primeira é a referência.
class ComparisonTable extends StatelessWidget {
  const ComparisonTable({required this.items, super.key});

  final List<Simulation> items;

  Widget _value(BuildContext context, ShownCell value) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value.value, style: AppText.bodyStrong.copyWith(color: c.text)),
        if (value.difference case final difference?)
          Text(
            difference,
            style: AppText.support.copyWith(color: c.textSecondary),
          ),
        if (value.highlight case final highlight?)
          Wrap(
            spacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(AppIcons.best, size: AppSizes.iconSmall, color: c.highlight),
              Text(
                highlight,
                style: AppText.support.copyWith(color: c.highlight),
              ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final names = [for (final item in items) item.snapshot.details.name];
    final rows = comparisonRows([
      for (final item in items) item.snapshot.costing,
    ]);
    return CfCompareTable(
      lastLabel: 'Ver a coluna ${names.last}',
      header: [
        for (final (index, name) in names.indexed)
          (
            semantics: index == 0 ? '$name, referência' : name,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyStrong.copyWith(color: c.text),
                ),
                if (index == 0)
                  Text(
                    'Referência',
                    style: AppText.support.copyWith(color: c.textSecondary),
                  ),
              ],
            ),
          ),
      ],
      rows: [
        for (final row in rows)
          (
            label: row.label,
            cells: [
              for (final (index, value) in row.cells.indexed)
                (
                  child: _value(context, value),
                  semantics: [
                    row.label,
                    names[index],
                    value.value,
                    if (value.difference != null)
                      'diferença ${value.difference}',
                    ?value.highlight,
                  ].join(', '),
                ),
            ],
          ),
      ],
    );
  }
}
