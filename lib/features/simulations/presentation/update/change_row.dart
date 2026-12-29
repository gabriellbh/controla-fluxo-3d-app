import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';

/// Um valor antes e depois, com a diferença quando há.
class ChangeRow extends StatelessWidget {
  const ChangeRow({
    required this.label,
    required this.before,
    required this.after,
    this.difference,
    super.key,
  });

  final String label;
  final String before;
  final String after;
  final String? difference;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    return MergeSemantics(
      child: Semantics(
        label: [
          '$label: de $before para $after',
          if (difference != null) 'diferença $difference',
        ].join(', '),
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                Text(label, style: secondary),
                CfPairWrap(
                  start: Wrap(
                    spacing: AppSpacing.md,
                    children: [
                      Text(
                        before,
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                      Text(
                        '→',
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                      Text(
                        after,
                        style: AppText.section.copyWith(color: c.text),
                      ),
                    ],
                  ),
                  end: Text(difference ?? '', style: secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
