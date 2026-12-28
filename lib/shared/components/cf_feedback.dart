import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

enum CfNoteKind { info, warning, error, offline }

/// Aviso no conteúdo. Com [fullWidth], é a faixa abaixo do cabeçalho.
class CfNote extends StatelessWidget {
  const CfNote({
    required this.kind,
    required this.message,
    this.title,
    this.actionLabel,
    this.onAction,
    this.fullWidth = false,
    super.key,
  });

  final CfNoteKind kind;
  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (IconData icon, Color color, Color background) = switch (kind) {
      CfNoteKind.info => (AppIcons.info, c.highlight, c.highlightSoft),
      CfNoteKind.warning => (AppIcons.incomplete, c.warning, c.warningSoft),
      CfNoteKind.error => (AppIcons.error, c.loss, c.lossSoft),
      CfNoteKind.offline => (AppIcons.offline, c.text, c.border),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: fullWidth ? null : AppRadius.medium,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Icon(icon, size: AppSizes.iconSmall, color: color),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        if (title != null)
                          TextSpan(
                            text: '$title ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        TextSpan(text: message),
                      ],
                    ),
                    style: AppText.support.copyWith(color: c.text),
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
            ),
          ],
        ),
      ),
    );
  }
}

/// Vazio, erro e aviso de tela inteira.
class CfEmptyState extends StatelessWidget {
  const CfEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: 72,
      ),
      child: Column(
        spacing: AppSpacing.md,
        children: [
          Icon(icon, size: 32, color: c.textSecondary),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(color: c.text),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.textSecondary),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Bloco cinza do carregamento. Sem brilho em movimento.
class CfSkeleton extends StatelessWidget {
  const CfSkeleton({this.widthFactor = 1, this.height = 16, super.key});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: context.colors.border,
          borderRadius: AppRadius.small,
        ),
      ),
    ),
  );
}
