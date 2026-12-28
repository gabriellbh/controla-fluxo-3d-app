import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

@immutable
class CfSummaryValue {
  const CfSummaryValue({
    required this.label,
    required this.value,
    this.emphasis = false,
    this.color,
    this.icon,
  });

  final String label;
  final String value;
  final bool emphasis;
  final Color? color;

  /// Acompanha o prejuízo, para não depender só da cor.
  final IconData? icon;
}

/// Resumo fixo acima da ação principal, em Nova simulação e Registrar venda.
/// Fica dentro do rodapé do Scaffold, então nunca cobre o campo em edição.
class CfSummaryBar extends StatelessWidget {
  const CfSummaryBar({
    required this.values,
    this.onExpand,
    this.missingCount = 0,
    this.compact = false,
    this.note,
    super.key,
  });

  final List<CfSummaryValue> values;

  /// Ausente quando não há o que expandir, como em Novo rolo.
  final VoidCallback? onExpand;

  /// Com dado faltando, os valores somem e dão lugar à contagem.
  final int missingCount;

  /// Teclado aberto.
  final bool compact;

  /// Por que os valores estão vazios, como "Informe o peso e o preço."
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = compact || isLargeText(context);
    return MergeSemantics(
      child: Semantics(
        button: onExpand != null,
        hint: onExpand == null ? null : 'Mostra o resultado completo',
        child: Material(
          color: c.surfaceNav,
          shape: Border(top: BorderSide(color: c.border)),
          child: InkWell(
            onTap: onExpand,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  compact ? 8 : 10,
                  12,
                  compact ? 8 : 10,
                ),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    Expanded(
                      child: missingCount > 0
                          ? _missing(context)
                          : note == null
                          ? _values(context, small)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _values(context, small),
                                Text(
                                  note!,
                                  style: AppText.support.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (onExpand != null)
                      Icon(
                        AppIcons.chevronUp,
                        size: 22,
                        color: c.textSecondary,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _values(BuildContext context, bool small) {
    final c = context.colors;
    return Wrap(
      spacing: 28,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (final item in values)
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xs,
                  children: [
                    if (item.icon != null)
                      Icon(
                        item.icon,
                        size: AppSizes.iconStatus,
                        color: item.color,
                      ),
                    Flexible(
                      child: Text(
                        item.label,
                        style: AppText.support.copyWith(
                          color: item.icon == null
                              ? c.textSecondary
                              : item.color,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  item.value,
                  style:
                      (item.emphasis
                              ? (small ? AppText.title : AppText.headline)
                              : (small ? AppText.bodyStrong : AppText.title))
                          .copyWith(color: item.color ?? c.text),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _missing(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          missingCount == 1 ? 'Falta 1 dado' : 'Faltam $missingCount dados',
          style: AppText.bodyStrong.copyWith(color: c.warning),
        ),
        Text(
          'Toque para ver a lista',
          style: AppText.support.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
