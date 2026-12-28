import 'package:flutter/widgets.dart';

import '../../../app/theme/app_dimens.dart';
import '../../../shared/components/components.dart';
import '../domain/channel.dart';

/// Padrão, não configurado e arquivado; `null` quando nada se aplica.
Widget? channelStatus(ChannelSummary channel) {
  final statuses = [
    if (channel.isDefault) const CfStatus(CfStatusKind.isDefault),
    if (!channel.isConfigured) const CfStatus(CfStatusKind.notConfigured),
    if (channel.isArchived) const CfStatus(CfStatusKind.archived),
  ];
  return statuses.isEmpty
      ? null
      : Wrap(spacing: AppSpacing.md, children: statuses);
}
