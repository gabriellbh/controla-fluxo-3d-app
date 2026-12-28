import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/lists/list_search_field.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/printer.dart';
import '../../domain/printer_rules.dart';
import '../printer_status.dart';
import '../printer_texts.dart';
import '../printers_area.dart';
import 'printer_filter_sheet.dart';

typedef PrinterListCubit = PagedListCubit<PrinterSummary, PrinterFilters>;

class PrinterListPage extends StatefulWidget {
  const PrinterListPage({required this.deps, super.key});

  final PrintersDeps deps;

  @override
  State<PrinterListPage> createState() => _PrinterListPageState();
}

class _PrinterListPageState extends State<PrinterListPage> {
  late final PrinterListCubit _cubit = PagedListCubit(
    load: widget.deps.printers.list,
    idOf: (printer) => printer.id,
    filters: const PrinterFilters(),
    changes: widget.deps.changes,
    entity: 'printer',
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _filter() async {
    final chosen = await showPrinterFilterSheet(
      context,
      current: _cubit.state.filters,
    );
    if (chosen != null && !_cubit.isClosed) await _cubit.applyFilters(chosen);
  }

  Widget _header() {
    final search = ListSearchField(
      cubit: _cubit,
      hint: 'Buscar nome, fabricante ou modelo',
    );
    final filters =
        BlocBuilder<
          PrinterListCubit,
          PagedListState<PrinterSummary, PrinterFilters>
        >(
          bloc: _cubit,
          builder: (context, state) =>
              CfFilterButton(count: state.filters.activeCount, onTap: _filter),
        );
    return isLargeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [search, filters],
          )
        : Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(child: search),
              filters,
            ],
          );
  }

  Widget _row(BuildContext context, PrinterSummary printer) {
    final missing = missingForSimulation(
      purchasePrice: printer.purchasePrice,
      lifespanHours: printer.lifespanHours,
      defaultPower: printer.defaultPower,
    );
    final depreciation = depreciationPerHour(
      printer.purchasePrice,
      printer.lifespanHours,
    );
    return CfListRow(
      title: printer.name,
      titleStatus: printerStatus(
        archived: printer.isArchived,
        complete: missing.isEmpty,
      ),
      dimmed: printer.isArchived,
      subtitle: [
        ?printer.model,
        formatPower(printer.defaultPower),
        'depreciação ${formatCostPerHour(depreciation)}',
      ].join(' · '),
      status: printer.isDefault ? const CfStatus(CfStatusKind.isDefault) : null,
      details: missing.isEmpty
          ? null
          : Text(
              missingText(missing),
              style: AppText.support.copyWith(color: context.colors.text),
            ),
      onTap: () => context.push(PrinterRoutes.printer(printer.id)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const AppMaxTextScale(
        max: AppTextScale.header,
        child: Text('Impressoras'),
      ),
      actions: [
        IconButton(
          onPressed: () => context.push(PrinterRoutes.create),
          tooltip: 'Nova impressora',
          icon: const Icon(AppIcons.add),
        ),
      ],
    ),
    body: PagedListView(
      cubit: _cubit,
      header: _header(),
      itemBuilder: _row,
      emptyTitle: 'Nenhuma impressora ativa',
      emptyMessage: 'Cadastre uma impressora para calcular os custos.',
      createLabel: 'Nova impressora',
      onCreate: () => context.push(PrinterRoutes.create),
      emptyFilteredTitle: 'Nenhuma impressora com esses filtros',
      errorTitle: 'Não foi possível carregar as impressoras',
    ),
  );
}
