import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Situação em ícone e texto. A cor só reforça.
enum CfStatusKind {
  approved('Aprovada'),
  inReview('Em análise'),
  completed('Concluída'),
  pending('Pendente'),
  cancelled('Cancelada'),
  incomplete('Incompleta'),
  complete('Completa'),
  notConfigured('Não configurado'),
  active('Ativo'),
  inactive('Inativo'),
  archived('Arquivado'),
  isDefault('Padrão'),
  adjusted('Ajustado'),
  ready('Pronto'),
  toDo('Falta fazer');

  const CfStatusKind(this.label);

  final String label;
}

class CfStatus extends StatelessWidget {
  const CfStatus(this.kind, {this.label, super.key});

  final CfStatusKind kind;

  /// Troca o texto quando o gênero pede, como "Ativa".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (IconData icon, Color color) = switch (kind) {
      CfStatusKind.approved ||
      CfStatusKind.completed ||
      CfStatusKind.complete ||
      CfStatusKind.active ||
      CfStatusKind.ready => (AppIcons.done, c.profit),
      CfStatusKind.inReview => (AppIcons.waiting, c.textSecondary),
      CfStatusKind.pending => (AppIcons.waiting, c.warning),
      CfStatusKind.cancelled => (AppIcons.cancelled, c.textSecondary),
      CfStatusKind.incomplete ||
      CfStatusKind.notConfigured => (AppIcons.incomplete, c.warning),
      CfStatusKind.inactive => (AppIcons.inactive, c.textSecondary),
      CfStatusKind.archived => (AppIcons.archived, c.textSecondary),
      CfStatusKind.isDefault => (AppIcons.favorite, c.highlight),
      CfStatusKind.adjusted => (AppIcons.adjusted, c.highlight),
      CfStatusKind.toDo => (AppIcons.todo, c.textSecondary),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        Icon(icon, size: AppSizes.iconStatus, color: color),
        Flexible(
          child: Text(
            label ?? kind.label,
            style: AppText.label.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
