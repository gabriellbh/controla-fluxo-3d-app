import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/lists/filter_sheet.dart';
import '../../domain/material_type.dart';
import '../../domain/roll.dart';

const _statuses = {
  RollStatus.active: 'Ativos',
  RollStatus.archived: 'Arquivados',
  RollStatus.all: 'Todos',
};

const _sorts = {
  RollSort.newest: 'Cadastro mais recente',
  RollSort.costAsc: 'Menor custo por grama',
  RollSort.costDesc: 'Maior custo por grama',
  RollSort.purchaseNewest: 'Compra mais recente',
  RollSort.purchaseOldest: 'Compra mais antiga',
};

/// Sem [types], o grupo de tipo aparece desativado.
Future<RollFilters?> showRollFilterSheet(
  BuildContext context, {
  required RollFilters current,
  required List<MaterialTypeOption>? types,
}) => showFilterSheet<RollFilters>(
  context,
  current: current,
  cleared: const RollFilters(),
  applyLabel: 'Ver rolos',
  builder: (context, draft, update) {
    RollFilters change({
      ({String id, String name})? type,
      bool allTypes = false,
      RollStatus? status,
      RollSort? sort,
    }) => RollFilters(
      type: allTypes ? null : type ?? draft.type,
      status: status ?? draft.status,
      sort: sort ?? draft.sort,
    );

    Widget group(String title, List<Widget> chips, [String? note]) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(title, style: AppText.label),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: chips,
        ),
        if (note != null)
          Text(
            note,
            style: AppText.support.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        group('Tipo', [
          CfChip(
            label: 'Todos os tipos',
            selected: draft.type == null,
            onTap: types == null ? null : () => update(change(allTypes: true)),
          ),
          for (final type in types ?? const <MaterialTypeOption>[])
            CfChip(
              label: type.name,
              selected: draft.type?.id == type.id,
              onTap: () => update(change(type: type)),
            ),
        ], types == null ? 'Não foi possível carregar os tipos.' : null),
        group('Situação', [
          for (final MapEntry(key: status, value: label) in _statuses.entries)
            CfChip(
              label: label,
              selected: draft.status == status,
              onTap: () => update(change(status: status)),
            ),
        ]),
        group('Ordem', [
          for (final MapEntry(key: sort, value: label) in _sorts.entries)
            CfChip(
              label: label,
              selected: draft.sort == sort,
              onTap: () => update(change(sort: sort)),
            ),
        ]),
      ],
    );
  },
);
