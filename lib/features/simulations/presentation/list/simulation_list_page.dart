import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/lists/list_search_field.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/simulation.dart';
import '../form/pick_sheet.dart';
import '../simulation_status.dart';
import '../simulations_area.dart';
import 'comparison_selection.dart';
import 'simulation_filter_sheet.dart';

typedef SimulationListCubit =
    PagedListCubit<SimulationSummary, SimulationFilters>;

class SimulationListPage extends StatefulWidget {
  const SimulationListPage({
    required this.deps,
    required this.selection,
    super.key,
  });

  final SimulationsDeps deps;
  final ComparisonSelection selection;

  @override
  State<SimulationListPage> createState() => _SimulationListPageState();
}

class _SimulationListPageState extends State<SimulationListPage> {
  late final SimulationListCubit _cubit = PagedListCubit(
    load: widget.deps.simulations.list,
    idOf: (simulation) => simulation.id,
    filters: const SimulationFilters(),
    changes: widget.deps.changes,
    entity: 'simulation',
  )..load();

  ComparisonSelection get _selection => widget.selection;

  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_router != null) return;
    _router = GoRouter.of(context);
    _router!.routerDelegate.addListener(_leftList);
  }

  /// A seleção é perdida ao sair da lista, como ao trocar de aba.
  void _leftList() {
    final path = _router!.routerDelegate.currentConfiguration.uri.path;
    if (!path.startsWith(SimulationRoutes.list) && !_selection.isClosed) {
      _selection.stop();
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_leftList);
    _cubit.close();
    super.dispose();
  }

  /// Cada grupo falha sozinho (RN-009-24).
  Future<SimulationFilterOptions> _options() async {
    Future<T?> read<T>(Future<T> Function() load) async {
      try {
        return await load();
      } on AppError {
        return null;
      }
    }

    final deps = widget.deps;
    final (channels, printers, types) = await (
      read(deps.channels.listOptions),
      read(deps.printers.listOptions),
      read(deps.types.options),
    ).wait;
    return (
      channels: channels,
      printers: printers,
      types: types == null
          ? null
          : [for (final type in types) (id: type.id, name: type.name)],
    );
  }

  Future<void> _filter() async {
    final options = await _options();
    if (!mounted) return;
    final chosen = await showSimulationFilterSheet(
      context,
      current: _cubit.state.filters,
      options: options,
    );
    if (chosen != null && !_cubit.isClosed) await _cubit.applyFilters(chosen);
  }

  Future<void> _sort() async {
    final current = _cubit.state.filters.sort;
    final chosen = await showPickSheet(
      context,
      title: 'Ordenar por',
      selected: current.name,
      options: [
        for (final MapEntry(key: sort, value: label) in simulationSorts.entries)
          (id: sort.name, title: label, subtitle: null),
      ],
    );
    if (chosen == null || chosen == current.name || _cubit.isClosed) return;
    await _cubit.applyFilters(
      withSort(_cubit.state.filters, SimulationSort.values.byName(chosen)),
    );
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      ListSearchField(cubit: _cubit, hint: 'Buscar por nome'),
      BlocBuilder<
        SimulationListCubit,
        PagedListState<SimulationSummary, SimulationFilters>
      >(
        bloc: _cubit,
        builder: (context, state) => Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            CfFilterButton(count: state.filters.activeCount, onTap: _filter),
            CfChip(
              label: simulationSorts[state.filters.sort]!,
              icon: AppIcons.sort,
              trailingIcon: AppIcons.chevronDown,
              onTap: _sort,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _row(BuildContext context, SimulationSummary item) =>
      BlocBuilder<ComparisonSelection, List<String>?>(
        bloc: _selection,
        builder: (context, selected) => _simulation(context, item, selected),
      );

  Widget _simulation(
    BuildContext context,
    SimulationSummary item,
    List<String>? selected,
  ) {
    final price = formatMoney(item.suggestedPrice);
    final checked = selected?.contains(item.id) ?? false;
    final full = (selected?.length ?? 0) >= maxCompared;
    return CfListRow(
      title: item.name,
      value: price,
      valueSemantics: 'preço sugerido $price',
      subtitle: [
        formatDate(item.createdAt),
        item.channelName,
        piecesLabel(item.pieces),
        if (selected != null && selected.firstOrNull == item.id) 'referência',
      ].join(' · '),
      leading: selected == null
          ? null
          : Checkbox(
              value: checked,
              onChanged: checked || !full
                  ? (_) => _selection.toggle(item.id)
                  : null,
            ),
      details: selected != null
          ? null
          : CfPairWrap(
              start: Text(
                'Custo ${formatMoney(item.unitCost)} · '
                'margem ${formatPercent(item.netMargin)}',
                style: AppText.support.copyWith(color: context.colors.text),
              ),
              end: simulationStatus(item.status),
            ),
      onTap: selected == null
          ? () => context.push(SimulationRoutes.simulation(item.id))
          : () => _selection.toggle(item.id),
      onLongPress: selected == null ? () => _selection.start(item.id) : null,
    );
  }

  Widget _footer(List<String> selected) {
    final count = selected.length;
    final note = count < minCompared
        ? 'Selecione ao menos 2.'
        : count >= maxCompared
        ? 'Limite de 4 simulações.'
        : null;
    return CfFooterActions(
      children: [
        Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              if (note != null)
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: AppText.support.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              CfButton(
                label: count < minCompared
                    ? 'Comparar'
                    : 'Comparar $count simulações',
                onPressed: count < minCompared
                    ? null
                    : () => context.push(SimulationRoutes.compare(selected)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ComparisonSelection, List<String>?>(
        bloc: _selection,
        builder: (context, selected) => PopScope(
          canPop: selected == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _selection.stop();
          },
          child: Scaffold(
            appBar: selected == null
                ? null
                : AppBar(
                    leading: IconButton(
                      onPressed: _selection.stop,
                      tooltip: 'Fechar a seleção',
                      icon: const Icon(AppIcons.close),
                    ),
                    title: const AppMaxTextScale(
                      max: AppTextScale.header,
                      child: Text('Escolha de 2 a 4'),
                    ),
                  ),
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selected == null)
                    CfTabHeader(
                      title: 'Simulações',
                      actions: [
                        IconButton(
                          onPressed: _selection.start,
                          tooltip: 'Comparar simulações',
                          icon: const Icon(AppIcons.compare),
                        ),
                        IconButton(
                          onPressed: () =>
                              openNewSimulation(context, widget.deps),
                          tooltip: 'Nova simulação',
                          icon: const Icon(AppIcons.add),
                        ),
                      ],
                    ),
                  Expanded(
                    child: PagedListView(
                      cubit: _cubit,
                      header: _header(),
                      itemBuilder: _row,
                      emptyTitle: 'Nenhuma simulação ainda',
                      emptyMessage:
                          'Informe o que o fatiador mostrou para saber o '
                          'custo e o preço de uma peça.',
                      createLabel: 'Nova simulação',
                      onCreate: () => openNewSimulation(context, widget.deps),
                      emptyFilteredTitle: 'Nenhuma simulação com esses filtros',
                      errorTitle: 'Não foi possível carregar as simulações',
                    ),
                  ),
                  if (selected != null) _footer(selected),
                ],
              ),
            ),
          ),
        ),
      );
}
