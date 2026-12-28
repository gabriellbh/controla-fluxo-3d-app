import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Filtro, ordenação e opção em folha. Selecionado: fundo, cor e marca.
class CfChip extends StatelessWidget {
  const CfChip({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    this.trailingIcon,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;

  /// Sem ícone próprio, o selecionado mostra a marca.
  final IconData? icon;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.highlight : c.text;
    final leading = icon ?? (selected ? AppIcons.check : null);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.highlightSoft : c.background,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.medium,
          side: BorderSide(color: selected ? c.highlight : c.borderField),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.touch,
              minWidth: AppSizes.touch,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (leading != null) Icon(leading, size: 18, color: color),
                  Flexible(
                    child: Text(
                      label,
                      style: AppText.label.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (trailingIcon != null)
                    Icon(trailingIcon, size: 16, color: color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Abre os filtros da lista, dizendo quantos estão ativos (RF-M003-11).
class CfFilterButton extends StatelessWidget {
  const CfFilterButton({required this.count, required this.onTap, super.key});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CfChip(
    label: count == 0 ? 'Filtros' : 'Filtros: $count',
    icon: AppIcons.filters,
    selected: count > 0,
    onTap: onTap,
  );
}

/// Alternância entre poucas opções, como Margem e Markup ou Gráfico e Tabela.
class CfSegmented<T> extends StatelessWidget {
  const CfSegmented({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entries = options.entries.toList();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadius.medium,
        border: Border.all(color: c.borderField),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, color: c.borderField),
              Expanded(
                child: _segment(context, entries[i], entries[i].key == value),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    MapEntry<T, String> entry,
    bool selected,
  ) {
    final c = context.colors;
    final color = selected ? c.highlight : c.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.highlightSoft : c.background,
        child: InkWell(
          onTap: () => onChanged(entry.key),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touch),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (selected) Icon(AppIcons.check, size: 16, color: color),
                  Flexible(
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma de poucas opções que pedem explicação. Selecionada: borda, fundo e
/// marca.
class CfOptionCard extends StatelessWidget {
  const CfOptionCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    this.focusNode,
    super.key,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: c.background,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.medium,
            side: BorderSide(
              color: selected ? c.highlight : c.borderField,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            focusNode: focusNode,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.touch),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppText.bodyStrong.copyWith(color: c.text),
                          ),
                          Text(
                            description,
                            style: AppText.support.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(
                        AppIcons.check,
                        size: AppSizes.iconSmall,
                        color: c.highlight,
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
}
