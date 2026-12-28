import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';

enum CfButtonVariant { primary, secondary, text, danger, dangerSolid }

/// Botão. Sem [onPressed], fica desabilitado; com [loading], bloqueado
/// enquanto salva (RN-M003-03).
class CfButton extends StatelessWidget {
  const CfButton({
    required this.label,
    required this.onPressed,
    this.variant = CfButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final CfButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// 48 de altura, para ações dentro do conteúdo. O padrão, 52, é do rodapé.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;

    final (
      Color background,
      Color foreground,
      Color border,
    ) = switch (variant) {
      CfButtonVariant.primary => (c.action, c.onAction, c.action),
      CfButtonVariant.secondary => (c.background, c.text, c.borderField),
      CfButtonVariant.text => (
        Colors.transparent,
        c.highlight,
        Colors.transparent,
      ),
      CfButtonVariant.danger => (c.background, c.loss, c.loss),
      CfButtonVariant.dangerSolid => (c.loss, c.background, c.loss),
    };
    final idle = enabled || loading;

    return TextButton(
      onPressed: enabled ? onPressed : null,
      style: TextButton.styleFrom(
        minimumSize: Size(
          AppSizes.touch,
          compact ? AppSizes.touch : AppSizes.control,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        backgroundColor: idle ? background : c.border,
        disabledBackgroundColor: idle ? background : c.border,
        foregroundColor: foreground,
        disabledForegroundColor: loading ? foreground : c.textSecondary,
        side: BorderSide(color: idle ? border : c.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.medium),
        textStyle: AppText.bodyStrong,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: SizedBox.square(
                dimension: AppSizes.iconStatus,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              ),
            )
          else if (icon != null)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Icon(icon, size: AppSizes.iconSmall),
            ),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

/// Rodapé de formulário: ação principal fixa, acima do teclado e da área segura.
/// Com a fonte ampliada, os botões ficam um sobre o outro.
class CfFooterActions extends StatelessWidget {
  const CfFooterActions({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final stacked = isLargeText(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            0,
          ),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: children.reversed.toList(),
                )
              : Row(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final child in children) Expanded(child: child),
                  ],
                ),
        ),
      ),
    );
  }
}
