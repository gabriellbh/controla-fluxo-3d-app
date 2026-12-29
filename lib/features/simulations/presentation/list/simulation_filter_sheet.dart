import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/date_field.dart';
import '../../../../shared/lists/filter_sheet.dart';
import '../../domain/simulation.dart';
import '../form/pick_sheet.dart';
import '../simulation_status.dart';

/// Nulo é o grupo cujas opções não puderam ser lidas.
typedef SimulationFilterOptions = ({
  List<ArchivableOption>? channels,
  List<ArchivableOption>? printers,
  List<FilterChoice>? types,
});

const simulationSorts = {
  SimulationSort.newest: 'Mais recentes',
  SimulationSort.name: 'Nome',
  SimulationSort.costAsc: 'Menor custo',
  SimulationSort.priceDesc: 'Maior preço',
  SimulationSort.marginDesc: 'Maior margem',
};

const _allTypes = '';
const _loadFailed = 'Não foi possível carregar as opções.';
const periodError = 'A data inicial deve ser até a data final.';

SimulationFilters _copy(
  SimulationFilters base, {
  SimulationStatus? Function()? status,
  FilterChoice? Function()? channel,
  FilterChoice? Function()? printer,
  FilterChoice? Function()? materialType,
  String? Function()? from,
  String? Function()? to,
  SimulationSort? sort,
}) => SimulationFilters(
  status: status == null ? base.status : status(),
  channel: channel == null ? base.channel : channel(),
  printer: printer == null ? base.printer : printer(),
  materialType: materialType == null ? base.materialType : materialType(),
  from: from == null ? base.from : from(),
  to: to == null ? base.to : to(),
  sort: sort ?? base.sort,
);

SimulationFilters withSort(SimulationFilters base, SimulationSort sort) =>
    _copy(base, sort: sort);

/// Uma opção por grupo; tocar na escolhida a tira. Arquivados continuam
/// disponíveis para o histórico.
Future<SimulationFilters?> showSimulationFilterSheet(
  BuildContext context, {
  required SimulationFilters current,
  required SimulationFilterOptions options,
}) => showFilterSheet<SimulationFilters>(
  context,
  current: current,
  // A ordem não é filtro: limpar não a muda.
  cleared: SimulationFilters(sort: current.sort),
  applyLabel: 'Ver simulações',
  canApply: (draft) => !draft.periodInverted,
  builder: (context, draft, update) {
    Widget group(String title, List<Widget>? chips) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(title, style: AppText.label),
        if (chips == null)
          Text(_loadFailed, style: AppText.support)
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: chips,
          ),
      ],
    );

    List<Widget>? choices(
      List<ArchivableOption>? items,
      FilterChoice? selected,
      ValueChanged<FilterChoice?> choose, {
      required String mark,
    }) => items == null
        ? null
        : [
            for (final item in items)
              CfChip(
                label: item.isArchived ? '${item.name} ($mark)' : item.name,
                selected: selected?.id == item.id,
                onTap: () => choose(
                  selected?.id == item.id
                      ? null
                      : (id: item.id, name: item.name),
                ),
              ),
          ];

    Future<void> pickType(List<FilterChoice> types) async {
      final id = await showPickSheet(
        context,
        title: 'Tipo de material',
        selected: draft.materialType?.id ?? _allTypes,
        options: [
          (id: _allTypes, title: 'Todos os materiais', subtitle: null),
          for (final type in types)
            (id: type.id, title: type.name, subtitle: null),
        ],
      );
      if (id == null) return;
      update(
        _copy(
          draft,
          materialType: () => types.where((type) => type.id == id).firstOrNull,
        ),
      );
    }

    final types = options.types;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        group('Situação', [
          for (final status in SimulationStatus.values)
            CfChip(
              label: simulationStatusLabel(status),
              selected: draft.status == status,
              onTap: () => update(
                _copy(
                  draft,
                  status: () => draft.status == status ? null : status,
                ),
              ),
            ),
        ]),
        group(
          'Canal',
          choices(
            options.channels,
            draft.channel,
            (choice) => update(_copy(draft, channel: () => choice)),
            mark: 'arquivado',
          ),
        ),
        group(
          'Impressora',
          choices(
            options.printers,
            draft.printer,
            (choice) => update(_copy(draft, printer: () => choice)),
            mark: 'arquivada',
          ),
        ),
        CfSelectField(
          label: 'Tipo de material',
          value: draft.materialType?.name,
          placeholder: 'Todos os materiais',
          error: types == null ? _loadFailed : null,
          onTap: types == null ? null : () => pickType(types),
        ),
        DateField(
          label: 'Criadas de',
          value: draft.from,
          clearable: true,
          onChanged: (value) => update(_copy(draft, from: () => value)),
        ),
        DateField(
          label: 'Até',
          value: draft.to,
          clearable: true,
          error: draft.periodInverted ? periodError : null,
          onChanged: (value) => update(_copy(draft, to: () => value)),
        ),
      ],
    );
  },
);
