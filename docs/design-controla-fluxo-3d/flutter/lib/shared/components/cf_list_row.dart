import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Item de lista: nome e valor na primeira linha, contexto e situação na segunda.
/// Quando não cabem lado a lado, o valor desce para a linha de baixo.
class CfListRow extends StatelessWidget {
  const CfListRow({
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
    this.status,
    this.details,
    this.leading,
    this.cancelled = false,
    this.dimmed = false,
    this.showChevron = false,
    super.key,
  });

  final String title;
  final VoidCallback? onTap;
  final String? value;
  final String? subtitle;
  final Widget? status;
  final Widget? details;
  final Widget? leading;

  /// Valor riscado. A situação em texto acompanha sempre.
  final bool cancelled;

  /// Registro inativo ou arquivado.
  final bool dimmed;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                if (leading != null) leading!,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      CfPairWrap(
                        start: Text(
                          title,
                          style: AppText.bodyStrong.copyWith(
                            color: dimmed ? c.textSecondary : c.text,
                          ),
                        ),
                        end: value == null
                            ? null
                            : Text(
                                value!,
                                style: AppText.bodyStrong.copyWith(
                                  color: cancelled ? c.textSecondary : c.text,
                                  decoration: cancelled ? TextDecoration.lineThrough : null,
                                ),
                              ),
                      ),
                      if (subtitle != null || status != null)
                        CfPairWrap(
                          start: Text(
                            subtitle ?? '',
                            style: AppText.support.copyWith(color: c.textSecondary),
                          ),
                          end: status,
                        ),
                      if (details != null) details!,
                    ],
                  ),
                ),
                if (showChevron)
                  Icon(AppIcons.chevronRight, size: AppSizes.iconSmall, color: c.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dois conteúdos nas pontas da linha. Se não couberem, o segundo desce.
class CfPairWrap extends StatelessWidget {
  const CfPairWrap({required this.start, this.end, super.key});

  final Widget start;
  final Widget? end;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      children: [start, if (end != null) end!],
    ),
  );
}

/// Rótulo e valor. Dado ausente aparece como travessão, nunca como zero.
class CfKeyValue extends StatelessWidget {
  const CfKeyValue({
    required this.label,
    required this.value,
    this.strong = false,
    this.valueColor,
    this.showDivider = true,
    super.key,
  });

  final String label;
  final String? value;
  final bool strong;
  final Color? valueColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = strong ? AppText.bodyStrong : AppText.body;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: showDivider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              )
            : null,
        child: CfPairWrap(
          start: Text(label, style: style.copyWith(color: strong ? c.text : c.textSecondary)),
          end: Text(
            value ?? '—',
            semanticsLabel: value == null ? 'não informado' : null,
            style: style.copyWith(color: valueColor ?? c.text),
          ),
        ),
      ),
    );
  }
}
