import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../shared/components/components.dart';
import '../../../materials/domain/roll_rules.dart';
import '../../domain/parameter_update.dart';
import '../../domain/simulation.dart';
import '../form/pick_sheet.dart';

/// O custo padrão, que não é um rolo.
const _defaultCost = '';

/// A escolha do que entra no lugar dos itens arquivados.
class SubstituteFields extends StatelessWidget {
  const SubstituteFields({
    required this.unavailable,
    required this.registry,
    required this.lineTypes,
    required this.chosen,
    required this.onChanged,
    super.key,
  });

  final Unavailable unavailable;
  final SimulationSources registry;

  /// O tipo de cada linha de material, na ordem.
  final List<String?> lineTypes;
  final Substitutes chosen;
  final ValueChanged<Substitutes> onChanged;

  Widget _field(
    BuildContext context, {
    required String label,
    required String? selected,
    required List<PickOption> options,
    required ValueChanged<String> onChosen,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: CfSelectField(
      label: label,
      value: options
          .where((option) => option.id == selected)
          .firstOrNull
          ?.title,
      onTap: () async {
        final id = await showPickSheet(
          context,
          title: label,
          selected: selected,
          options: options,
        );
        if (id != null && context.mounted) onChosen(id);
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (unavailable.printer)
        _field(
          context,
          label: 'Impressora no lugar da arquivada',
          selected: chosen.printerId,
          options: [
            for (final item in registry.printers)
              (id: item.id, title: item.name, subtitle: null),
          ],
          onChosen: (id) => onChanged((
            printerId: id,
            channelId: chosen.channelId,
            rolls: chosen.rolls,
          )),
        ),
      for (final index in unavailable.lines)
        _field(
          context,
          label: 'Rolo no lugar do arquivado, material ${index + 1}',
          selected: chosen.rolls.containsKey(index)
              ? chosen.rolls[index] ?? _defaultCost
              : null,
          options: [
            for (final roll in registry.rolls)
              if (roll.materialTypeId == lineTypes[index])
                (
                  id: roll.id,
                  title: [
                    rollTitle(
                      materialName: roll.materialName,
                      color: roll.color,
                    ),
                    ?roll.brand,
                  ].join(' · '),
                  subtitle: null,
                ),
            (id: _defaultCost, title: 'Custo padrão', subtitle: null),
          ],
          onChosen: (id) => onChanged((
            printerId: chosen.printerId,
            channelId: chosen.channelId,
            rolls: {...chosen.rolls, index: id == _defaultCost ? null : id},
          )),
        ),
      if (unavailable.channel)
        _field(
          context,
          label: 'Canal no lugar do arquivado',
          selected: chosen.channelId,
          options: [
            for (final item in registry.channels)
              (id: item.id, title: item.name, subtitle: null),
          ],
          onChosen: (id) => onChanged((
            printerId: chosen.printerId,
            channelId: id,
            rolls: chosen.rolls,
          )),
        ),
    ],
  );
}
