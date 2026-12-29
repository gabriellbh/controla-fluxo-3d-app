import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';

/// Uma linha de "Falta configurar": o que falta e o atalho.
class PendingRow extends StatelessWidget {
  const PendingRow({
    required this.title,
    required this.action,
    required this.onTap,
    this.support,
    super.key,
  });

  final String title;
  final String? support;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final large = isLargeText(context);
    final link = Text(
      action,
      style: AppText.label.copyWith(
        color: c.highlight,
        fontWeight: FontWeight.w600,
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.control),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Icon(
                    AppIcons.incomplete,
                    size: AppSizes.iconSmall,
                    color: c.warning,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppText.bodyStrong.copyWith(color: c.text),
                        ),
                        if (support != null)
                          Text(
                            support!,
                            style: AppText.support.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        if (large) link,
                      ],
                    ),
                  ),
                  if (!large) link,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
