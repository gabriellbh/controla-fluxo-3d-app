import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../../pricing/domain/pricing.dart';
import '../../domain/simulation.dart';
import '../price_test/price_test_page.dart';
import '../result/result_blocks.dart';
import '../simulation_status.dart';
import '../simulations_area.dart';
import 'simulation_data.dart';
import 'simulation_detail_cubit.dart';

class SimulationDetailPage extends StatefulWidget {
  const SimulationDetailPage({required this.deps, required this.id, super.key});

  final SimulationsDeps deps;
  final String id;

  @override
  State<SimulationDetailPage> createState() => _SimulationDetailPageState();
}

class _SimulationDetailPageState extends State<SimulationDetailPage> {
  late final _cubit = SimulationDetailCubit(
    id: widget.id,
    simulations: widget.deps.simulations,
    changes: widget.deps.changes,
  )..refresh();

  /// Fica na tela até a próxima ação (RN-M003-04).
  String? _error;
  bool _approving = false;

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _approve(Simulation simulation) async {
    setState(() {
      _error = null;
      _approving = true;
    });
    final result = await _cubit.approve(simulation);
    if (result == null || !mounted) return;
    setState(() => _approving = false);
    switch (result.error) {
      case null:
        _toast('Simulação aprovada.');
      case AppErrorCode.notFound:
        _toast('Este registro foi excluído.');
        context.go(SimulationRoutes.list);
      case final code:
        setState(() => _error = code.message);
        if (code == AppErrorCode.conflict) await _cubit.refresh();
    }
  }

  String _authorship(Simulation simulation) {
    final info = simulation.info;
    String line(String verb, String? who, String at) =>
        '$verb ${who == null ? '' : 'por $who '}em ${formatDate(at)}';
    return [
      line('Criada', info.createdBy, info.createdAt),
      if (info.version > 1) line('Atualizada', info.updatedBy, info.updatedAt),
    ].join('\n');
  }

  List<Widget> _content(BuildContext context, Simulation simulation) {
    final details = simulation.snapshot.details;
    final costing = simulation.snapshot.costing;
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    const gap = SizedBox(height: AppSpacing.lg);
    final description = details.description;
    final notes = details.notes;
    final extras = details.extraCostsDescription;

    return [
      if (_error case final error?) ...[
        CfNote(kind: CfNoteKind.error, message: error),
        gap,
      ],
      Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          simulationStatus(details.status),
          Text(
            [
              formatDate(simulation.info.createdAt),
              costing.channelName,
              piecesLabel(costing.pieces),
            ].join(' · '),
            style: secondary,
          ),
        ],
      ),
      gap,
      ResultHeadline(price: costing.quote.suggested.price),
      gap,
      ResultRuler(unitCost: costing.cost.unitCost, quote: costing.quote),
      const SizedBox(height: AppSpacing.sm),
      DiscountRoom(quote: costing.quote),
      if (details.status == SimulationStatus.underReview) ...[
        gap,
        CfButton(
          label: 'Aprovar',
          loading: _approving,
          onPressed: () => _approve(simulation),
        ),
      ],
      gap,
      CfButton(
        label: 'Testar um preço',
        variant: CfButtonVariant.secondary,
        // Com os valores salvos, não com os cadastros de hoje.
        onPressed: () => openPriceTest(context, (
          name: details.name,
          channelName: costing.channelName,
          unitCost: costing.cost.unitCost,
          quote: costing.quote,
          rulesVersion: costing.rulesVersion,
          fees: SaleFees(
            commission: costing.commission,
            tax: costing.tax,
            fixedFee: costing.fixedFee,
            fixedFeeBasis: costing.fixedFeeBasis,
            unitsPerOrder: costing.unitsPerOrder,
          ),
        )),
      ),
      gap,
      ResultAmounts(quote: costing.quote, pieces: costing.pieces),
      const SizedBox(height: AppSpacing.xl),
      CostComposition(cost: costing.cost),
      if (description != null) textSection(context, 'Descrição', description),
      ...simulationData(context, costing),
      if (extras != null)
        textSection(context, 'Descrição dos outros custos', extras),
      if (notes != null) textSection(context, 'Observações', notes),
      gap,
      Text(_authorship(simulation), style: secondary),
      gap,
      CfButton(
        label: 'Nova simulação',
        icon: AppIcons.add,
        variant: CfButtonVariant.secondary,
        onPressed: () => openNewSimulation(context, widget.deps),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Simulation>(
    cubit: _cubit,
    title: 'Simulação',
    titleOf: (simulation) => simulation.snapshot.details.name,
    errorTitle: 'Não foi possível carregar a simulação',
    missingTitle: 'Esta simulação não existe mais',
    backLabel: 'Ver as simulações',
    onBack: () => context.go(SimulationRoutes.list),
    builder: _content,
  );
}
