import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/lists/filter_sheet.dart';
import '../../domain/channel.dart';

const _statuses = {
  ChannelStatus.active: 'Ativos',
  ChannelStatus.archived: 'Arquivados',
  ChannelStatus.all: 'Todos',
};

Future<ChannelFilters?> showChannelFilterSheet(
  BuildContext context, {
  required ChannelFilters current,
}) => showFilterSheet<ChannelFilters>(
  context,
  current: current,
  cleared: const ChannelFilters(),
  applyLabel: 'Ver canais',
  builder: (context, draft, update) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text('Situação', style: AppText.label),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final MapEntry(key: value, value: label) in _statuses.entries)
            CfChip(
              label: label,
              selected: value == draft.status,
              onTap: () => update(ChannelFilters(status: value)),
            ),
        ],
      ),
    ],
  ),
);
