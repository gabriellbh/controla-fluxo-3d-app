import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/lists/filter_sheet.dart';
import '../../domain/printer.dart';

const _registrations = {
  PrinterRegistration.all: 'Todas',
  PrinterRegistration.complete: 'Completas',
  PrinterRegistration.incomplete: 'Incompletas',
};

const _statuses = {
  PrinterStatus.active: 'Ativas',
  PrinterStatus.archived: 'Arquivadas',
  PrinterStatus.all: 'Ativas e arquivadas',
};

const _sorts = {
  PrinterSort.nameAsc: 'Nome de A a Z',
  PrinterSort.nameDesc: 'Nome de Z a A',
  PrinterSort.powerAsc: 'Menor potência',
  PrinterSort.powerDesc: 'Maior potência',
};

Future<PrinterFilters?> showPrinterFilterSheet(
  BuildContext context, {
  required PrinterFilters current,
}) => showFilterSheet<PrinterFilters>(
  context,
  current: current,
  cleared: const PrinterFilters(),
  applyLabel: 'Ver impressoras',
  builder: (context, draft, update) {
    PrinterFilters change({
      PrinterRegistration? registration,
      PrinterStatus? status,
      PrinterSort? sort,
    }) => PrinterFilters(
      registration: registration ?? draft.registration,
      status: status ?? draft.status,
      sort: sort ?? draft.sort,
    );

    Widget group<T>(
      String title,
      Map<T, String> options,
      T selected,
      ValueChanged<T> onSelected,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(title, style: AppText.label),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: value, value: label) in options.entries)
              CfChip(
                label: label,
                selected: value == selected,
                onTap: () => onSelected(value),
              ),
          ],
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        group(
          'Cadastro',
          _registrations,
          draft.registration,
          (value) => update(change(registration: value)),
        ),
        group(
          'Situação',
          _statuses,
          draft.status,
          (value) => update(change(status: value)),
        ),
        group(
          'Ordem',
          _sorts,
          draft.sort,
          (value) => update(change(sort: value)),
        ),
      ],
    );
  },
);
