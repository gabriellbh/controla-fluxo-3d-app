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

enum _Action { review, create, duplicate, remove }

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

  Future<void> _setStatus(
    Simulation simulation,
    SimulationStatus status,
  ) async {
    setState(() {
      _error = null;
      _approving = status == SimulationStatus.approved;
    });
    final result = await _cubit.setStatus(simulation, status);
    if (result == null || !mounted) return;
    setState(() => _approving = false);
    switch (result.error) {
      case null:
        _toast(
          status == SimulationStatus.approved
              ? 'Simulação aprovada.'
              : 'Simulação em análise.',
        );
      case AppErrorCode.notFound:
        _leave('Este registro foi excluído.');
      case final code:
        setState(() => _error = code.message);
        // Relê: pode ter sido alterada, ou já ter gravado.
        if (code == AppErrorCode.conflict ||
            code == AppErrorCode.unknownResult) {
          await _cubit.refresh();
        }
    }
  }

  void _leave(String message) {
    _toast(message);
    context.go(SimulationRoutes.list);
  }

  Future<void> _remove(Simulation simulation) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir a simulação ${simulation.snapshot.details.name}?',
      message: 'Ela some do histórico, e isso não pode ser desfeito.',
      confirmLabel: 'Excluir simulação',
      cancelLabel: 'Manter',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(simulation);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null || AppErrorCode.notFound:
        _leave('Simulação excluída.');
      case final code:
        setState(() => _error = code.message);
        // Se já não existe, a releitura mostra.
        if (code == AppErrorCode.unknownResult) await _cubit.refresh();
    }
  }

  Future<void> _actions() async {
    final simulation = _cubit.state.record;
    if (simulation == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: simulation.snapshot.details.name,
      actions: [
        if (simulation.snapshot.details.status == SimulationStatus.approved)
          const CfAction(
            value: _Action.review,
            label: 'Voltar para Em análise',
            icon: AppIcons.waiting,
          ),
        const CfAction(
          value: _Action.create,
          label: 'Nova simulação',
          icon: AppIcons.add,
        ),
        const CfAction(
          value: _Action.duplicate,
          label: 'Duplicar',
          icon: AppIcons.duplicate,
        ),
        const CfAction(
          value: _Action.remove,
          label: 'Excluir',
          icon: AppIcons.delete,
          danger: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.review:
        await _setStatus(simulation, SimulationStatus.underReview);
      case _Action.create:
        await openNewSimulation(context, widget.deps);
      case _Action.duplicate:
        await context.push(SimulationRoutes.copy(simulation.info.id));
      case _Action.remove:
        await _remove(simulation);
    }
  }

  /// "Editar" fica visível, ao lado de "Aprovar" quando em análise. Com a
  /// fonte ampliada, um embaixo do outro.
  Widget _primary(Simulation simulation) {
    final buttons = [
      if (simulation.snapshot.details.status == SimulationStatus.underReview)
        CfButton(
          label: 'Aprovar',
          icon: AppIcons.done,
          loading: _approving,
          onPressed: () => _setStatus(simulation, SimulationStatus.approved),
        ),
      CfButton(
        label: 'Editar',
        icon: AppIcons.adjusted,
        variant: CfButtonVariant.secondary,
        onPressed: () =>
            context.push(SimulationRoutes.edit(simulation.info.id)),
      ),
    ];
    if (isLargeText(context) || buttons.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: buttons,
      );
    }
    return Row(
      spacing: AppSpacing.sm,
      children: [for (final button in buttons) Expanded(child: button)],
    );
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
      gap,
      _primary(simulation),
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
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Simulation>(
    cubit: _cubit,
    title: 'Simulação',
    titleOf: (simulation) => simulation.snapshot.details.name,
    errorTitle: 'Não foi possível carregar a simulação',
    missingTitle: 'Esta simulação não existe mais',
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações da simulação',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    backLabel: 'Ver as simulações',
    onBack: () => context.go(SimulationRoutes.list),
    builder: _content,
  );
}
