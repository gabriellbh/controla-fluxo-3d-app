import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';

/// O número que importa na tela: rótulo, valor e uma linha de apoio.
class CfHeroValue extends StatelessWidget {
  const CfHeroValue({
    required this.label,
    required this.value,
    this.valueSemantics,
    this.support,
    this.color,
    super.key,
  });

  final String label;
  final String value;
  final String? valueSemantics;
  final String? support;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: secondary),
          AppMaxTextScale(
            max: AppTextScale.display,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                semanticsLabel: valueSemantics,
                style: AppText.display.copyWith(color: color ?? c.text),
              ),
            ),
          ),
          if (support != null) Text(support!, style: secondary),
        ],
      ),
    );
  }
}

/// Seção de tela: título, ação opcional e conteúdo, com margem lateral.
class CfSection extends StatelessWidget {
  const CfSection({
    required this.title,
    required this.child,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.section.copyWith(color: c.text),
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: c.highlight,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(AppSizes.touch, AppSizes.touch),
                    textStyle: AppText.label.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(actionLabel!),
                ),
            ],
          ),
          if (actionLabel == null) const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}
