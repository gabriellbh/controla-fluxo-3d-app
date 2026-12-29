import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/simulation.dart';
import '../simulation_status.dart';
import '../simulations_area.dart';

typedef SimulationListCubit =
    PagedListCubit<SimulationSummary, SimulationFilters>;

class SimulationListPage extends StatefulWidget {
  const SimulationListPage({required this.deps, super.key});

  final SimulationsDeps deps;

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

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Widget _row(BuildContext context, SimulationSummary item) {
    final price = formatMoney(item.suggestedPrice);
    return CfListRow(
      title: item.name,
      value: price,
      valueSemantics: 'preço sugerido $price',
      subtitle: [
        formatDate(item.createdAt),
        item.channelName,
        piecesLabel(item.pieces),
      ].join(' · '),
      details: CfPairWrap(
        start: Text(
          'Custo ${formatMoney(item.unitCost)} · '
          'margem ${formatPercent(item.netMargin)}',
          style: AppText.support.copyWith(color: context.colors.text),
        ),
        end: simulationStatus(item.status),
      ),
      onTap: () => context.push(SimulationRoutes.simulation(item.id)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CfTabHeader(
            title: 'Simulações',
            actions: [
              IconButton(
                onPressed: () => openNewSimulation(context, widget.deps),
                tooltip: 'Nova simulação',
                icon: const Icon(AppIcons.add),
              ),
            ],
          ),
          Expanded(
            child: PagedListView(
              cubit: _cubit,
              itemBuilder: _row,
              emptyTitle: 'Nenhuma simulação ainda',
              emptyMessage:
                  'Informe o que o fatiador mostrou para saber o custo e o '
                  'preço de uma peça.',
              createLabel: 'Nova simulação',
              onCreate: () => openNewSimulation(context, widget.deps),
              emptyFilteredTitle: 'Nenhuma simulação com esses filtros',
              errorTitle: 'Não foi possível carregar as simulações',
            ),
          ),
        ],
      ),
    ),
  );
}
