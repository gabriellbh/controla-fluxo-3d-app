import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../domain/roll.dart';
import '../../domain/roll_rules.dart';
import '../materials_area.dart';

/// Um rolo em uma lista (RF-M005-02).
class RollRow extends StatelessWidget {
  const RollRow({required this.roll, super.key});

  final RollSummary roll;

  @override
  Widget build(BuildContext context) {
    final support = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    final perGram = formatCostPerGram(rollCostPerGram(roll.cost));
    final weight = formatWeight(roll.cost.netWeight);
    final total = formatMoney(rollTotalCost(roll.cost));
    final date = roll.purchaseDate == null
        ? 'Cadastrado em ${formatDate(roll.createdAt)}'
        : 'Comprado em ${formatDate(roll.purchaseDate)}';
    return CfListRow(
      title: rollTitle(materialName: roll.materialName, color: roll.color),
      value: perGram,
      valueSemantics: spokenText(perGram),
      dimmed: roll.isArchived,
      subtitle: [?roll.brand, weight].join(' · '),
      status: Text('$total no total', style: support),
      details: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(date, style: support),
          if (roll.isArchived) const CfStatus(CfStatusKind.archived),
        ],
      ),
      onTap: () => context.push(MaterialRoutes.roll(roll.id)),
    );
  }
}
